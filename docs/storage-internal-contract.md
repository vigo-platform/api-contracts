# Storage is an internal service

Storage no longer exposes a public REST API. `rest/storage.yaml` was removed in
Sprint 3 because publishing an OpenAPI document for it contradicted the rule that
no browser, athlete, coach or admin client may call Storage directly.

## The contract is gRPC

`grpc/storage.proto` (package `vigo.storage.v1`) is the complete interface.
Maven artifact: `ir.vigoapp.contracts:storage-grpc-contract:1.0.0`.

| RPC | Request | Response | Notes |
|---|---|---|---|
| `UploadFile` | client-streaming: `UploadMetadata` then `bytes chunk` | `UploadFileResponse` | Caller supplies `owner_user_id` and `purpose` |
| `GetFileMetadata` | `file_id` | `FileMetadata` | No object key, bucket or credentials |
| `GetPublicUrl` | `file_id` | stable URL | `FAILED_PRECONDITION` if the file is PRIVATE |
| `CreatePrivateDownloadUrl` | `file_id`, `ttl_seconds` | URL + `expires_at` | Caller must have authorized the user first |
| `DownloadFile` | `file_id` | server-streaming bytes | Fallback for the filesystem backend |
| `DeleteFile` | `file_id`, `owner_user_id` | status | `PERMISSION_DENIED` if not the owner |

## Who may call it

Only trusted backend services, in practice **User Service**. The gRPC port is
internal: it is not published, it requires mutual TLS with an exact caller
identity in production, and a plaintext mode exists only for local development
behind an explicit flag.

## Who authorizes what

- **User Service** decides whether a user may read a business document
  (ownership, subscription, admin role) and only then calls
  `CreatePrivateDownloadUrl`.
- **Storage** never decides business authorization. It validates content, stores
  bytes and metadata, and issues short-lived capabilities.

## Error mapping

`INVALID_ARGUMENT` bad input, `NOT_FOUND` unknown or deleted file,
`PERMISSION_DENIED` not the owner, `FAILED_PRECONDITION` wrong visibility or
backend unavailable, `RESOURCE_EXHAUSTED` size limit, `UNIMPLEMENTED` signed URLs
unavailable on this backend.
