# Plan order integration

## Create an order

User authenticates the athlete, validates the selected plan, and persists an
internal `purchase_reference` and an immutable `PlanQuote` before calling
`vigo.order.v1.OrderService/CreatePlanOrder` over mTLS. User sends the stored
reference, `athlete_id`, and quote on each attempt. The public purchase response
exposes `orderId` so the athlete can continue to payment with Order.

Order persists one order per `purchase_reference`. Reusing the reference with
the same athlete and quote returns the existing `order_id`, including after a
timeout or settlement. Reusing the reference with a different athlete or quote
returns gRPC `ALREADY_EXISTS`. Order manages payment and verifies settlement.

## Activate the subscription after settlement

After committing settlement, Order calls User directly on its internal REST
endpoint. It sends `orderId` in the path and `purchaseReference` and `settledAt`
in the JSON body. Use the Order service bearer token configured in User as
`ORDER_CALLBACK_TOKEN`.

```http
POST /internal/v1/orders/731/settlement
Authorization: Bearer <order-callback-token>
Content-Type: application/json

{
  "purchaseReference": 204,
  "settledAt": "2026-12-04T16:30:00Z"
}
```

`purchaseReference` is the positive 64-bit ID from `CreatePlanOrder` and
`settledAt` is the original settlement instant in RFC 3339 format. User binds
the purchase to `orderId` and activates access from `settledAt` for the duration
in its stored quote. `204 No Content` acknowledges activation or an already
applied settlement. User returns `404` for an unknown purchase reference and
`409` for an order ID that conflicts with the purchase or a cancelled
subscription. Order retries a timeout or temporary delivery failure with the
same path and body. A replay does not extend access.

See the [User OpenAPI contract](../rest/user.yaml) for the callback definition.

## Java contract release

User and Order use `ir.vigoapp.contracts:order-grpc-contract:2.0.0`, published
from `grpc/order/v2.0.0`. The generated package and `CreatePlanOrder` RPC path
stay the same. The request keeps field 1 for the purchase reference, and the
response contains `order_id` at field 1. Update User's client and Order's server
implementation together to switch activation to the REST callback.
