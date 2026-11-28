"""URL configuration for core app."""

from django.urls import path

from core.views import HealthCheckView, ProductAnalysisView

app_name = "core"

urlpatterns = [
    path("health/", HealthCheckView.as_view(), name="health-check"),
    path("products/analyze/", ProductAnalysisView.as_view(), name="product-analyze"),
]
