# Plan checkout and subscriptions

| File | What to use it for |
| --- | --- |
| [User OpenAPI](../rest/user.yaml) | Start a purchase and list the athlete's subscriptions. Look for the `Athlete checkout` tag. |
| [Order OpenAPI](../rest/order.yaml) | Read and filter orders, display the saved quote, and test payment. |

Send checkout requests through the configured API Gateway. Its local base URL
is `http://localhost:8080`. Send `Authorization: Bearer <access-token>` with each
request. Checkout JSON uses camelCase, including the envelope fields `success`,
`code`, `message`, `messageFa`, `data` and `timestamp`. Plan, order and subscription
IDs are positive numeric IDs.

## Checkout flow

| Step | Request | What to use from the response |
| --- | --- | --- |
| Start the purchase | `POST /api/v1/users/me/plans/{plan_id}/purchase` | HTTP `200` with `data.orderId`. Keep this ID for checkout. |
| Show the order | `GET /api/v1/orders/{order_id}` | Display `data.plan.title`, `data.plan.durationDays`, and the saved `data.plan.amount` and `data.plan.currency`. `IRR` amounts are in rials. |
| Run the test payment | `POST /api/v1/orders/{order_id}/fake-payment` with an empty body | HTTP `200` confirms `data.status = SETTLED` and `data.subscriptionActivationStatus = ACTIVATED`. |
| Refresh my subscriptions | `GET /api/v1/users/me/subscriptions` | Read `data.content` for the active view. Set `active=false` for expired and cancelled subscriptions. |

The public coach-plan details endpoint `GET /api/v1/coaches/{coach_id}/plan/{plan_id}`
returns the selected plan ID as `data.id`. Use it in the purchase path. User reads
the price and duration from its catalogue and saves a quote for the purchase.

```http
POST /api/v1/users/me/plans/42/purchase
Authorization: Bearer <access-token>
Content-Type: application/json

{"idempotencyKey":"7ebda44d-e116-4cfd-a29a-c31e9333c7c4"}
```

Generate one UUID per purchase attempt. After a timeout or `503 ORDER_UNAVAILABLE`,
retry the same POST with the same plan ID and UUID. Order creation may already be
complete. User also accepts `Idempotency-Key` with an empty body. If you send the
header and a JSON body, both values must match. Use the JSON form in the browser
because the Gateway's default cross-origin allowlist permits `Content-Type` and
`Authorization`.

New orders start as `CREATED`, including orders with a zero amount. Test payment
is available to the owning athlete when `ORDER_FAKE_PAYMENT_ENABLED=true`.
If the payment POST times out or returns `503 SUBSCRIPTION_ACTIVATION_PENDING`,
retry the same payment POST with the same order ID. `GET /api/v1/orders/{order_id}`
can show `SETTLED` with activation still `PENDING`. Treat `ACTIVATED` as confirmation
that User granted subscription access. A completed payment replay returns the same
result and preserves the original settlement time.

## Order and subscription history

| View | Request | Pagination |
| --- | --- | --- |
| Orders | `GET /api/v1/orders` | `data.items` |
| Active subscriptions | `GET /api/v1/users/me/subscriptions?active=true` | `data.content` |
| Past subscriptions | `GET /api/v1/users/me/subscriptions?active=false` | `data.content` |

Both lists return newest entries first and use `page` (default `0`) and `size`
(default `20`, maximum `100`). Both return `totalElements` and `totalPages` in
`data`. Orders support exact filters that can be combined, including `status`,
`orderId`, `purchaseReference`, `athleteId`, `planId`, `coachId`, `title`, `amount`
and `currency`. An athlete sees their own orders and subscriptions. An admin can
read all orders. `planArchived` describes the current catalogue state and leaves
the subscription's access window intact. Older subscriptions may have null quote
fields or `orderId`.

## Service integration

User saves a purchase reference and quote, then calls `CreatePlanOrder` over
mTLS using `ir.vigoapp.contracts:order-grpc-contract:2.0.0`. Order creates one
order per purchase reference. A replay with the same athlete and quote returns
the existing order ID. A different athlete or quote for the same reference
returns `ALREADY_EXISTS`.

After saving settlement, Order calls `ActivatePlanSubscription` over mTLS using
`ir.vigoapp.contracts:users-grpc-contract:3.1.1`. It sends the original purchase
reference, the order ID and the saved settlement timestamp. User starts access
at settlement and calculates expiry from the saved plan duration. Replaying a
successful activation preserves the original access window.
