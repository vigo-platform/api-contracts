# api-contracts

API contracts in three distinct categories: REST (`rest/`), gRPC (`grpc/`),
and messaging (`messaging/`). Notification command contracts live under
[`messaging/notification/`](messaging/notification/README.md).

---

## REST Contracts (OpenAPI 3.0.3)

For plan checkout, see the [integration guide](docs/order-integration.md), the
[User contract](rest/user.yaml) for purchase requests and subscriptions, and the
[Order contract](rest/order.yaml) for order details, filters and test payment.

### Viewing & Inspecting `.yaml` Contracts
To view, validate, and test the OpenAPI specifications interactively:
- **Swagger Editor (Online):** Copy the contents of any `.yaml` file and paste it into **[https://editor.swagger.io/](https://editor.swagger.io/)**.
- **Multiple Outcomes per Status Code:** When an HTTP status code (such as `200 OK`) has multiple possible states (e.g., direct login vs. 2FA step), use the **Examples** dropdown inside Swagger UI to inspect each scenario.
- **IDE & API Clients:** Open directly in IntelliJ IDEA / VS Code (with the OpenAPI extension) or import the `.yaml` file into **Bruno** or **Postman**.

### Standard Response Structure
REST endpoints return a JSON envelope. The HTTP response carries the status code separately.

```json
{
  "success": true,
  "code": "STRING_STATUS_OR_ERROR_CODE",
  "message": "English human-readable message",
  "messageFa": "پیام فارسی برای نمایش به کاربر",
  "data": {},
  "timestamp": "2026-10-18T18:30:00Z"
}
```

#### Envelope Fields & Behavior by Status Code
- **`success`** (`boolean`): `true` for `2xx` responses, `false` for `4xx` and `5xx` errors.
- **`code`** (`string`): Machine-readable identifier in `UPPER_SNAKE_CASE` (e.g., `AUTH_SUCCESS`, `VALIDATION_FAILED`, `INVALID_CREDENTIALS`) used by clients for conditional logic.
- **`message` & `messageFa`** (`string`): Localized human-readable descriptions of the result.
- **`timestamp`** (`string`): UTC response timestamp in `ISO-8601` format.
- **`data`** (`object | array | null`):
  - **`2xx` (Success):** Contains the main response payload object (or `null` for void operations like logout).
  - **`400` (Validation Error):** Can contain an array of field-level validation errors (`[{ "field", "code", "message", "messageFa" }]`) or `null`.
  - **`429` (Rate Limit / Account Locked):** Contains lock timer metadata (`retry_after_seconds` and `locked_until`).
  - **`401`, `403`, `409`, `500` (Standard Errors):** Always `null`.

---

## gRPC Contracts (Protocol Buffers)

Java 17+ contract libraries are built from Protobuf and published to
[GitHub Packages](https://github.com/vigo-platform/api-contracts/packages).
Any `grpc/<name>.proto` can be built as an independent Maven artifact. There is
no contract registry, per-contract Maven module, or workflow list to maintain.
The JAR includes generated messages, client stubs, server base classes, and the
original `.proto` files. A sources JAR is also published. Transport configuration
and service implementations belong in the consuming applications.

### Repository layout

- `grpc/*.proto`: source contracts; each filename selects a Maven artifact.
- `rest/*.yaml`: REST contracts, independent of the gRPC build.
- `build-support/grpc-pom.xml`: shared Maven build template for every Proto.
- `scripts/grpc_release.py`: selects the Proto, stages imports, generates its POM,
  and checks numbered versions/latest before publication.
- `scripts/action_summary.py`: writes the short Actions Summary from actual step
  results, including failures, skipped publication, and downloadable build files.
- `.github/workflows/grpc-ci.yml`: verifies all contracts on relevant changes.
- `.github/workflows/publish-grpc.yml`: builds/publishes one contract selected by
  a tag or manual inputs. Its Summary shows each build/publication stage.
- `mvnw`, `mvnw.cmd`, `.mvn/wrapper/`: run the pinned Maven version on Unix/Windows.
- `tests/`: verifies dynamic selection, import staging, and release safety rules.
- `target/grpc/<name>/`: generated POM, staged Protos, generated Java, and JARs;
  excluded from Git and recreated during builds.

| Name | Proto | Maven artifact | Release tag |
| --- | --- | --- | --- |
| `users` | `grpc/users.proto` | `ir.vigoapp.contracts:users-grpc-contract` | `grpc/users/v1.3.0` |
| `namex` | `grpc/namex.proto` | `ir.vigoapp.contracts:namex-grpc-contract` | `grpc/namex/v1.1.1` |

The User contract is named `users.proto` to preserve the desired
`users-grpc-contract` artifact ID. The `namex` row illustrates adding any new
Proto; it does not require configuration changes. Filenames use lowercase
letters, digits, or hyphens, start with a letter, and match the name in the tag
exactly. Java and Proto package names are defined inside each file.

### Build locally

The Maven Wrapper downloads the pinned Maven distribution; no Maven installation
is required. The first build needs internet access to download public build tools
and dependencies. No GitHub token is needed to build locally.

```bash
# Build all contracts; default local version is 0.0.0-SNAPSHOT.
python3 scripts/grpc_release.py verify-all

# Build and install only User with a specific version.
python3 scripts/grpc_release.py prepare --contract users --version 1.3.0
./mvnw -f target/grpc/users/pom.xml clean install

# Check tag resolution and publication safety rules.
python3 scripts/grpc_release.py resolve --tag grpc/users/v1.3.0
python3 -m unittest discover -s tests -v
```

Windows users can run `mvnw.cmd` instead of `./mvnw`. Build output is in
`target/grpc/users/target/`. Generated POMs, staged Protos, and Java code are not
committed. A single shared template in `build-support/grpc-pom.xml` supplies
the compiler, dependency, and publishing configuration.

Preparation stages the selected Proto and any transitive local imports from
`grpc/`, preserving their import paths. Only these files are compiled and
packaged; unrelated Protos are excluded. External imports such as
`google/protobuf/timestamp.proto` are resolved by protoc from Maven dependencies.

### Publish automatically with a tag

Commit the source and workflows before creating the tag.
Tags use `grpc/<name>/v<MAJOR.MINOR.PATCH>` and select `grpc/<name>.proto` directly.
Only stable, three-part versions
are accepted; `v` belongs in the tag, not in the Maven version.

```bash
git tag grpc/users/v1.3.0
git push origin grpc/users/v1.3.0
```

The **Publish gRPC contract** workflow checks out the tagged commit, selects only
the named Proto, generates its Maven build and Java code, and publishes:

- `ir.vigoapp.contracts:users-grpc-contract:1.3.0`: immutable numbered release.
- `ir.vigoapp.contracts:users-grpc-contract:latest-SNAPSHOT`: moving alias of the
  highest published stable version for this contract.

For example, a later `grpc/users/v1.4.0` tag publishes `1.4.0` and updates
`latest-SNAPSHOT`. Publishing a backport such as `1.3.1` after `1.4.0` publishes
the numbered version without moving latest backwards. Versions are compared
numerically (`1.10.0` is newer than `1.9.0`). Maven uses `-SNAPSHOT` for mutable
versions, so the alias is named `latest-SNAPSHOT`, not the literal release version
`latest`. There is no mutable `latest` Git tag.

Registry publications are serialized with a queue to prevent concurrent updates
from racing. A rerun for the same commit skips an already-published numbered JAR
and can finish updating latest. Reusing a numbered version from another commit
fails; create a new version instead. A partially published release fails with an
explicit error so it can be inspected rather than overwritten. The JAR manifest
records both the original contract version and source commit, including for latest.

### Build or publish manually

After this workflow is on the repository's default branch:

1. Open **Actions → Publish gRPC contract → Run workflow**.
2. Select the source branch or tag to build.
3. Enter the filename without `.proto`, such as `users` or `namex`, and a version
   such as `1.3.0`, without `v`. This is free text, not a fixed list of contracts.
4. Leave **Publish to GitHub Packages** enabled to publish both the numbered release
   and, if newest, latest. Disable it for a build without publication.

Both automatic and manual runs attach the numbered JAR, sources JAR, and resolved
POM as downloadable workflow artifacts (14-day retention). Manual publication
does not create a Git tag; the selected source commit is recorded in the JAR.

### GitHub setup

The publisher uses the built-in `GITHUB_TOKEN` with `contents: read` and
`packages: write`; no publishing PAT needs to be committed or created. GitHub
Actions must be enabled and organization/repository policies must allow the
workflow to publish packages. The endpoint defaults to
`https://maven.pkg.github.com/vigo-platform/api-contracts`; Actions automatically
uses the current repository name if this project is forked or renamed.

The separate **Verify gRPC contracts** workflow discovers all top-level
`grpc/*.proto` files, builds them, and tests
release selection on relevant pull requests and pushes to `main`.

### Consume from another Maven project

Add this repository to the consuming project's `pom.xml`. Snapshots must be
enabled to resolve the moving latest alias:

```xml
<repositories>
    <repository>
        <id>github-vigo-contracts</id>
        <url>https://maven.pkg.github.com/vigo-platform/api-contracts</url>
        <releases>
            <enabled>true</enabled>
        </releases>
        <snapshots>
            <enabled>true</enabled>
            <updatePolicy>always</updatePolicy>
        </snapshots>
    </repository>
</repositories>
```

Use a pinned version for reproducible application builds:

```xml
<dependency>
    <groupId>ir.vigoapp.contracts</groupId>
    <artifactId>users-grpc-contract</artifactId>
    <version>1.3.0</version>
</dependency>
```

Or follow the newest stable contract automatically:

```xml
<dependency>
    <groupId>ir.vigoapp.contracts</groupId>
    <artifactId>users-grpc-contract</artifactId>
    <version>latest-SNAPSHOT</version>
</dependency>
```

Use `mvn -U ...` to force a metadata refresh if a cached alias is stale. Latest may
include a new major API version; pin a numbered version when compatibility must
be controlled. Artifact versions such as `1.3.0` are independent of the Proto
package `vigo.user.v1` and Java package `ir.vigoapp.contracts.user.v1`.

GitHub's Maven registry requires authentication even for public packages. Add
the following server to the consuming machine's `~/.m2/settings.xml`, merging it
with any existing settings. Its ID must match the repository ID above:

```xml
<settings xmlns="http://maven.apache.org/SETTINGS/1.0.0"
          xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
          xsi:schemaLocation="http://maven.apache.org/SETTINGS/1.0.0 https://maven.apache.org/xsd/settings-1.0.0.xsd">
    <servers>
        <server>
            <id>github-vigo-contracts</id>
            <username>${env.GITHUB_USERNAME}</username>
            <password>${env.GITHUB_PACKAGES_TOKEN}</password>
        </server>
    </servers>
</settings>
```

Set `GITHUB_USERNAME` and `GITHUB_PACKAGES_TOKEN` outside the repository. For local
consumption, use a personal access token **classic** with `read:packages`, owned
by an account that can access this repository (authorize organization SSO if
required). Do not commit the token. A workflow in a different private repository
also needs credentials authorized to read this repository; its default token
does not automatically have cross-repository access.

Applications can directly import `ir.vigoapp.contracts.user.v1.UserServiceGrpc`
and the generated message classes. They do not need to copy the Proto or run
code generation again. Choose the gRPC transport and align gRPC/Protobuf runtime
versions in the application, especially when another dependency manages them.

### Add another contract later

1. Add and commit `grpc/namex.proto` with its Proto/Java package options.
2. Push tag `grpc/namex/v1.1.1`.

The workflow automatically publishes
`ir.vigoapp.contracts:namex-grpc-contract:1.1.1` and, if newest for `namex`,
`ir.vigoapp.contracts:namex-grpc-contract:latest-SNAPSHOT`. No Maven module,
registry entry, script change, or workflow edit is needed. A tag whose matching
Proto does not exist fails with the exact missing path before building.

After publication, never renumber existing Proto fields or reuse deleted field
numbers/names; mark removed fields `reserved`. Comments describing validation,
authorization, and credential-version checks are implementation requirements, not generated
runtime checks.

### User credentials expiration (2.0.0)

`UserAuthInfo.credentials_expired` is a plain proto3 boolean at field number 9:
`true` means the password is expired; `false` means it is not expired. The User
service must explicitly set it on every returned `UserAuthInfo`. This covers
`GetUserById`, all three `GetUserLoginInfoByEmail/Phone/Id` RPCs (inside `user`),
and `CreateUser`. Existence checks return only a boolean and do not return a user.

The contract does not calculate expiration. The User service computes the value
from its password policy and stored data; Auth enforces the appropriate access
and password-change/recovery policy. Expiration is separate from account status.

Proto3 has no `required` keyword. Populating this value is mandatory for the
User service implementation, but is not enforced by Protobuf serialization.
Missing and explicitly false values both read as `false`; there is no
`hasCredentialsExpired()` method. Read `getCredentialsExpired()` directly.
Deploy the updated User implementation before Auth relies on this value,
otherwise an old server's omitted field will read as not expired. For login
responses, read it through `response.getUser()`; for `GetUserById`, read it directly.

### User mutation requests (3.0.0)

`CreateUserRequest` and `ChangeUserPasswordRequest` no longer accept an
`idempotency_key`. The key validation, deduplication, stored results, and retention
requirements have been removed from the contract. Deleted field numbers and
names remain reserved: field 6 on `CreateUserRequest` and field 3 on
`ChangeUserPasswordRequest`. All remaining field numbers are unchanged.

Database uniqueness still applies to signup. Repeating a completed signup may
return `ALREADY_EXISTS` instead of replaying the original result. Password updates
still require `expected_credential_version`; repeating a completed update with
the old version returns `ABORTED` instead of replaying a stored success.

Version `3.0.0` reflects removal of fields and their generated Java getters/setters
from the published API. Remove those builder/accessor calls when upgrading Auth
and User; no idempotency key needs to be generated or sent.

### User two-factor authentication (3.1.0)

`UserAuthInfo.two_factor_enabled` is a plain proto3 boolean at field number 10.
It indicates whether the account has 2FA enabled, independently of email/phone
verification. User must populate it in `GetUserById`, all three login lookups
(inside `user`), and `CreateUser`. Auth must require a second factor after
successful password verification when this value is `true`.

Java consumers read `getTwoFactorEnabled()` and producers set
`setTwoFactorEnabled(...)`. An omitted value reads as `false`, so deploy User
support before Auth relies on it. This field carries only enrollment status;
factor selection, secrets, OTPs, and verification remain outside this field.
Existing field numbers and RPC signatures are unchanged. This additive change
is released with tag `grpc/users/v3.1.0`.

### Athlete invitation acceptance (3.2.0)

The additive `users-grpc-contract:3.2.0` release introduces two RPCs on the
existing `vigo.user.v1.UserService`. All previous RPCs, message fields,
field numbers, reserved numbers/names, and package names remain unchanged.

Both endpoints are internal and **Auth-only**. User must authenticate the
service caller (production mTLS with the configured Auth identity) and enforce
per-RPC authorization; Order and other callers must be rejected. Protobuf
does not enforce identity, OTP proof, transactions, or idempotency by itself.
Auth owns password validation and verification, email OTP, required second
factors, and acceptance session state. Invitation codes, OTPs, password hashes,
and sensitive proof data must never be logged.

#### ValidateAthleteInvitation

| Request field | Type | Field number |
| --- | --- | --- |
| `email` | string | 1 |
| `code` | string | 2 |

| Response field | Type | Field number |
| --- | --- | --- |
| `invitation_id` | int64 | 1 |
| `athlete_id` | int64 | 2 |
| `generation` | int64 | 3 |
| `email` | string | 4 |
| `expires_at` | google.protobuf.Timestamp | 5 |

User validates the normalized email and invitation code against the current
pending, unexpired invitation. The response identifies the existing coach-athlete
roster entry and the current issuance generation. This is a read-only check:
it must not consume/reserve the invitation, create an account, change the
acceptance status, or link the athlete. A subsequent resend, revocation,
expiration, or acceptance can make the validated generation unusable.

#### CompleteAthleteInvitation

| Request field | Type | Field number |
| --- | --- | --- |
| `invitation_id` | int64 | 1 |
| `generation` | int64 | 2 |
| `email` | string | 3 |
| `completion_id` | string | 4 |
| `new_password_hash` (oneof account_proof) | string | 5 |
| `existing_account` (oneof account_proof) | ExistingAccountProof | 6 |

`ExistingAccountProof` contains `user_id` (int64, field 1) and
`credential_version` (int64, field 2). Exactly one proof is required;
an unset oneof must be rejected. All IDs, generations and credential versions
must be positive. The completion ID must be non-empty.

| Response field | Type | Field number |
| --- | --- | --- |
| `user_id` | int64 | 1 |
| `athlete_id` | int64 | 2 |
| `account_created` | bool | 3 |

1. Auth validates the invitation and verifies ownership of its returned email
   using OTP. It binds the verified session to the invitation ID, generation,
   and canonical email.
2. For a new account, Auth validates the chosen password and produces its
   complete encoded hash. For an existing account, Auth verifies its password
   and any required 2FA, then supplies the verified account ID and observed
   credential version. Auth must not send a raw password.
3. Auth generates a unique `completion_id` once for the logical operation,
   then calls completion with the session's invitation data and exactly one proof.
4. User revalidates the invitation ID, generation, canonical email, pending
   status and expiry, eligibility of the roster entry and account, and any
   current uniqueness constraints. For an existing account, it checks that the
   account matches the email and that its credential version is still current.
   New-account creation uses the existing roster data and server-assigned
   roles/status; User stores the supplied encoded hash unchanged.
5. The account creation or existing-account link, invitation acceptance, and
   durable idempotency result must commit together in one database transaction.
   A failure rolls back the entire operation. Neither validating the invitation
   nor verifying OTP alone performs the completion.

**Idempotency:** User stores the successful result for a completion ID, bound
to the original request (including invitation/generation, email, proof case
and proof identity). Reusing the same ID with identical input returns that
result before checking whether the invitation is still pending or unexpired,
preserving `account_created`. Reusing the ID with different input returns
`ALREADY_EXISTS`. A different completion ID cannot consume an already accepted
invitation again. Concurrent completions must be serialized or protected by
transactional constraints so no duplicate account, roster link or acceptance
side effect occurs. Do not retain or log sensitive proof material unnecessarily;
a secure request fingerprint can be used for equality checks. Auth retains the
original request (including the original encoded hash, not a freshly salted
hash) securely for retries after `UNAVAILABLE` or `DEADLINE_EXCEEDED`.

| gRPC status | Meaning |
| --- | --- |
| `INVALID_ARGUMENT` | Missing or malformed required fields or missing proof. |
| `NOT_FOUND` | Validate: no matching valid invitation. Complete: invitation or specified account does not exist. |
| `FAILED_PRECONDITION` | Complete: stale generation, expired/revoked/accepted invitation, email mismatch, or an ineligible account/roster entry. |
| `ALREADY_EXISTS` | Completion ID reused with different input, or account creation conflicts with an existing account. |
| `ABORTED` | Existing account credential version changed; Auth must reauthenticate before a new completion attempt. |
| `PERMISSION_DENIED` | Caller is not authorized as Auth. |

#### Release and deployment

This is a backward-compatible minor release. Older clients can continue calling
existing methods. Deploy User's implementations and Auth-only authorization before
Auth uses the new methods; older User servers return `UNIMPLEMENTED` for them.

```bash
python3 scripts/grpc_release.py prepare --contract users --version 3.2.0
./mvnw -f target/grpc/users/pom.xml clean verify
python3 scripts/grpc_release.py resolve --tag grpc/users/v3.2.0
```

Maven coordinate: `ir.vigoapp.contracts:users-grpc-contract:3.2.0`.
Release tag: `grpc/users/v3.2.0` (create after committing the updated contract).

### Contract versioning

Each Proto has independent `MAJOR.MINOR.PATCH` artifact versions:

| Change | Example | Release tag |
| --- | --- | --- |
| Compatible fix to an existing release | `1.3.0` → `1.3.1` | `grpc/users/v1.3.1` |
| Compatible addition, such as a new optional field or RPC | `1.3.1` → `1.4.0` | `grpc/users/v1.4.0` |
| Breaking change to the published API or required behavior | `1.4.0` → `2.0.0` | `grpc/users/v2.0.0` |

The field was introduced as optional in `1.4.0`. Version `2.0.0` removes optional
presence while preserving field number 9 and binary wire compatibility. It is
a major release because the generated Java API loses `hasCredentialsExpired()`
and the builder's `clearCredentialsExpired()` no longer restores an unknown
state. Consumers must migrate to the plain boolean semantics above. Wire
compatibility alone does not guarantee that an older server calculates expiration.

Published numbered versions are immutable: never move a release tag or overwrite
its package. A new release needs a new version. The Proto package
`vigo.user.v1` is independent of minor/patch artifact versions and remains
unchanged for `2.0.0` because this change preserves the gRPC wire API; introducing
an incompatible wire API requires planning its package/service migration too.
`latest-SNAPSHOT` is a moving alias, so pin a
numbered version when application builds must be reproducible.
