"""Tests for health check endpoint."""

import pytest
from django.contrib.auth import get_user_model
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient


@pytest.fixture
def api_client():
    return APIClient()


@pytest.mark.django_db
def test_health_check_returns_200(api_client):
    """Verify GET /api/v1/health/ returns 200, status ok, and Asia/Kathmandu timezone."""
    url = reverse("api_v1:core:health-check")
    response = api_client.get(url)

    assert response.status_code == status.HTTP_200_OK
    data = response.json()
    assert data["status"] == "ok"
    assert data["database"] == "connected"
    assert data["timezone"] == "Asia/Kathmandu"
    assert "utc_time" in data
    assert "local_time" in data


@pytest.mark.django_db
def test_product_analysis_offline_rules(api_client):
    user = get_user_model().objects.create_user(
        email="scanner@example.com",
        password="Password123!",
        phone="9800000000",
    )
    api_client.force_authenticate(user=user)

    response = api_client.post(
        reverse("api_v1:core:product-analyze"),
        {
            "label_text": (
                "Niacinamide serum with hyaluronic acid. Fragrance free."
            )
        },
        format="multipart",
    )

    assert response.status_code == status.HTTP_200_OK
    data = response.json()
    assert data["analysis_source"] == "offline"
    assert "Niacinamide" in data["ingredients"]
    assert "Hyaluronic acid" in data["ingredients"]
    assert data["suitability"]["oily"] is True
