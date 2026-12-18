# Secret service

Port 8014. This service stores versioned project secrets and delivers merged environments to runtime
through authenticated internal routes.

* Production requires `SECRETS_MASTER_KEY`, a base64 or hexadecimal encoding of 32 random bytes.
  Keep an offline copy. The fixed development fallback is refused in production.
* Secret values use AES-256-GCM. List operations return metadata and hints. An individual lookup can
  return plaintext to an owner, admin or user with the `secrets_reveal` grant. Successful reveals are audited.
* Supported environments are `development`, `preview`, `staging` and `production`. Use `all` only
  for values that can safely be shared with every environment, including previews.
* Rotation uses `SECRETS_KEY_VERSION`, the previous key and version, and the protected
  `POST /internal/rotate-master-key` route. Follow [Operations](../../docs/OPERATIONS.md#rotating-secrets).
  See [Access control](../../docs/ACCESS_CONTROL.md) for grant semantics.
