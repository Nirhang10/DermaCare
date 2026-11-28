"""URL routing for payments."""

from django.urls import path

from payments.views import (
    CreateOrderView,
    GatewayWebhookView,
    InitiateCheckoutView,
    OrderDetailView,
    VerifyPaymentView,
    esewa_checkout_form,
    esewa_return,
)

app_name = "payments"

urlpatterns = [
    path("orders/create/", CreateOrderView.as_view(), name="create_order"),
    path("orders/<uuid:order_id>/", OrderDetailView.as_view(), name="order_detail"),
    path("checkout/initiate/", InitiateCheckoutView.as_view(), name="initiate_checkout"),
    path("esewa/checkout/<str:token>/", esewa_checkout_form, name="esewa_checkout_form"),
    path("esewa/return/", esewa_return, name="esewa_return"),
    path("verify/", VerifyPaymentView.as_view(), name="verify_payment"),
    path("webhook/<str:gateway>/", GatewayWebhookView.as_view(), name="gateway_webhook"),
]
