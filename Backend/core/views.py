"""Core views including system health check."""

import base64
import json
import os
import re
import urllib.request

from django.db import connection
from django.utils import timezone
from drf_spectacular.utils import extend_schema, inline_serializer
from rest_framework import fields, permissions, status
from rest_framework.parsers import FormParser, MultiPartParser
from rest_framework.response import Response
from rest_framework.views import APIView


class HealthCheckView(APIView):
    """System health check endpoint for monitoring, load balancers, and Flutter."""

    permission_classes = [permissions.AllowAny]

    @extend_schema(
        summary="System Health Check",
        description="Returns system operational status, UTC & Asia/Kathmandu timestamps, and database health.",
        responses={
            200: inline_serializer(
                name="HealthCheckResponse",
                fields={
                    "status": fields.CharField(default="ok"),
                    "environment": fields.CharField(),
                    "timezone": fields.CharField(default="Asia/Kathmandu"),
                    "utc_time": fields.DateTimeField(),
                    "local_time": fields.DateTimeField(),
                    "database": fields.CharField(default="connected"),
                },
            ),
            503: inline_serializer(
                name="HealthCheckErrorResponse",
                fields={
                    "status": fields.CharField(default="unhealthy"),
                    "database": fields.CharField(),
                },
            ),
        },
        tags=["System"],
    )
    def get(self, request):
        db_status = "connected"
        http_status = status.HTTP_200_OK

        try:
            with connection.cursor() as cursor:
                cursor.execute("SELECT 1;")
                cursor.fetchone()
        except Exception as exc:
            db_status = f"disconnected: {str(exc)}"
            http_status = status.HTTP_503_SERVICE_UNAVAILABLE

        now_utc = timezone.now()
        local_time = timezone.localtime(now_utc)

        payload = {
            "status": "ok" if http_status == status.HTTP_200_OK else "unhealthy",
            "timezone": str(timezone.get_current_timezone_name()),
            "utc_time": now_utc.isoformat(),
            "local_time": local_time.isoformat(),
            "database": db_status,
        }

        return Response(payload, status=http_status)


class ProductAnalysisView(APIView):
    """Analyze a skincare product label with OpenAI vision or offline rules."""

    permission_classes = [permissions.IsAuthenticated]
    parser_classes = [MultiPartParser, FormParser]

    def post(self, request):
        label_text = str(request.data.get("label_text", "")).strip()
        image = request.FILES.get("image")

        if not label_text and image is None:
            return Response(
                {
                    "error": {
                        "code": "validation_error",
                        "message": "Upload a product photo or enter the visible label text.",
                        "details": None,
                    }
                },
                status=status.HTTP_400_BAD_REQUEST,
            )

        api_key = os.getenv("OPENAI_API_KEY", "").strip()
        if api_key:
            try:
                result = self._analyze_with_openai(api_key, label_text, image)
                result["analysis_source"] = "openai"
                return Response(result, status=status.HTTP_200_OK)
            except Exception as exc:
                result = self._offline_analysis(label_text)
                result["analysis_source"] = "offline"
                result["ai_error"] = str(exc)
                return Response(result, status=status.HTTP_200_OK)

        result = self._offline_analysis(label_text)
        result["analysis_source"] = "offline"
        return Response(result, status=status.HTTP_200_OK)

    def _analyze_with_openai(self, api_key, label_text, image):
        content = [
            {
                "type": "text",
                "text": (
                    "Analyze this skincare product label for a patient in Nepal. "
                    "Return valid JSON only with: productName, category, ingredients "
                    "(array), benefits (array), cautions (array), suitability "
                    "(normal/dry/oily/sensitive/combination), usage (string), "
                    "verdict (string), and disclaimer (string). Do not diagnose."
                ),
            }
        ]
        if label_text:
            content.append({"type": "text", "text": f"Label text: {label_text}"})
        if image is not None:
            mime = getattr(image, "content_type", None) or "image/jpeg"
            image_bytes = image.read()
            content.append(
                {
                    "type": "image_url",
                    "image_url": {
                        "url": f"data:{mime};base64,"
                        f"{base64.b64encode(image_bytes).decode('ascii')}"
                    },
                }
            )

        body = json.dumps(
            {
                "model": "gpt-4o-mini",
                "messages": [
                    {
                        "role": "system",
                        "content": (
                            "You are a cautious skincare education assistant. "
                            "Identify product facts, flag interactions and irritation risks, "
                            "and state that this is not a medical diagnosis."
                        ),
                    },
                    {"role": "user", "content": content},
                ],
                "max_tokens": 700,
                "temperature": 0.2,
            }
        ).encode("utf-8")

        request = urllib.request.Request(
            "https://api.openai.com/v1/chat/completions",
            data=body,
            headers={
                "Authorization": f"Bearer {api_key}",
                "Content-Type": "application/json",
            },
            method="POST",
        )
        with urllib.request.urlopen(request, timeout=30) as response:
            payload = json.loads(response.read().decode("utf-8"))

        raw = payload["choices"][0]["message"]["content"].strip()
        if raw.startswith("```"):
            raw = re.sub(r"^```(?:json)?\s*", "", raw)
            raw = re.sub(r"\s*```$", "", raw)
        parsed = json.loads(raw)
        parsed.setdefault("productName", "Unknown skincare product")
        parsed.setdefault("category", "Skincare product")
        parsed.setdefault("ingredients", [])
        parsed.setdefault("benefits", [])
        parsed.setdefault("cautions", [])
        parsed.setdefault("suitability", {})
        parsed.setdefault("usage", "Follow the directions printed on the package.")
        parsed.setdefault(
            "verdict",
            "Review the ingredient and usage information before use.",
        )
        parsed.setdefault(
            "disclaimer",
            "Educational guidance only. Patch test first and consult a dermatologist "
            "for persistent skin concerns.",
        )
        return parsed

    def _offline_analysis(self, label_text):
        text = label_text.lower()
        ingredients = []
        benefits = []
        cautions = []
        suitability = {
            "normal": True,
            "dry": False,
            "oily": False,
            "sensitive": False,
            "combination": True,
        }

        checks = [
            ("niacinamide", "Niacinamide", "Helps support the skin barrier and oil balance."),
            ("hyaluronic acid", "Hyaluronic acid", "Adds surface hydration."),
            ("ceramide", "Ceramides", "Supports moisture retention and barrier repair."),
            ("salicylic acid", "Salicylic acid", "May help unclog pores and reduce blemishes."),
            ("benzoyl peroxide", "Benzoyl peroxide", "May reduce acne bacteria but can cause dryness."),
            ("retinol", "Retinol", "Supports skin renewal but requires slow introduction and SPF."),
            ("vitamin c", "Vitamin C", "Antioxidant that may brighten the appearance of dark spots."),
            ("sunscreen", "Sunscreen", "Helps protect against UV damage."),
        ]
        found = []
        for needle, name, benefit in checks:
            if needle in text:
                found.append(name)
                benefits.append(benefit)

        caution_checks = [
            ("fragrance", "Added fragrance may irritate sensitive or reactive skin."),
            ("parfum", "Perfume may irritate sensitive or reactive skin."),
            ("essential oil", "Essential oils may irritate sensitive skin."),
            ("alcohol denat", "Alcohol denat may feel drying to some skin types."),
            ("retinol", "Avoid combining with strong exfoliating acids initially."),
            ("benzoyl peroxide", "May bleach fabric and increase dryness or irritation."),
            ("hydroquinone", "Hydroquinone requires dermatologist supervision."),
        ]
        for needle, caution in caution_checks:
            if needle in text:
                cautions.append(caution)

        if "salicylic acid" in text or "benzoyl peroxide" in text or "retinol" in text:
            suitability["sensitive"] = False
        if "hyaluronic acid" in text or "ceramide" in text:
            suitability["dry"] = True
        if "salicylic acid" in text or "niacinamide" in text:
            suitability["oily"] = True

        verdict = "This label appears suitable for general skincare use."
        if cautions:
            verdict = "Review cautiously and patch test before full use."
        elif not found:
            verdict = "Specific active ingredients could not be confirmed from the supplied text."

        product_name = "Skincare product"
        match = re.search(r"(?i)(cleanser|serum|moisturizer|cream|sunscreen|gel|toner|lotion)", text)
        if match:
            product_name = match.group(1).title()

        return {
            "productName": product_name,
            "category": "Skincare product",
            "ingredients": found,
            "benefits": benefits or ["The product type could not be verified from the supplied text."],
            "cautions": cautions or ["Patch test first, especially if you have sensitive skin."],
            "suitability": suitability,
            "usage": (
                "Use according to the printed package directions. Introduce one new "
                "product at a time and stop if persistent irritation occurs."
            ),
            "verdict": verdict,
            "disclaimer": (
                "Educational guidance only, not a medical diagnosis or dermatologist "
                "prescription."
            ),
        }
