# Storage buckets

Created by `20261101001400_storage.sql` (`insert … on conflict do nothing`).
Policies live on `storage.objects`; authorization is derived from the object
path, never from client-supplied metadata.

| Bucket | Public | Max size | MIME types | Path | Write | Read |
| --- | --- | --- | --- | --- | --- | --- |
| `avatars` | yes | 2 MB | jpeg, png, webp | `<user_id>/<uuid>.<ext>` or `companies/<company_id>/<uuid>.<ext>` | the user / `manage_company` | everyone |
| `listing-images` | yes | 8 MB | jpeg, png, webp, heic | `<listing_id>/<uuid>.<ext>` | listing managers, listing not suspended/removed | everyone |
| `listing-videos` | yes | 100 MB | mp4, quicktime | `<listing_id>/<uuid>.<ext>` | same | everyone |
| `banner-images` | yes | 5 MB | jpeg, png, webp | any | administrator | everyone |
| `company-documents` | **no** | 10 MB | pdf, jpeg, png | `<company_id>/<uuid>.<ext>` | `manage_company` (insert only); delete: admin | `manage_company`, admin |
| `chat-attachments` | **no** | 25 MB | images, mp4/mov, m4a/aac/mp3/ogg/webm, pdf, doc/docx | `<conversation_id>/<sender_id>/<uuid>.<ext>` | participants with send rights, own folder only | conversation readers; hidden once the message is deleted for everyone |
| `cv-files` | **no** | 5 MB | pdf, doc, docx | `<user_id>/<uuid>.<ext>` | the user | the user, employers of a non-withdrawn application using that CV, admin |
| `support-attachments` | **no** | 10 MB | jpeg, png, webp, pdf | `<ticket_id>/<uploader_id>/<uuid>.<ext>` | ticket owner (ticket not closed), admin | ticket owner, admin |

## Upload flows

1. Client uploads to the bucket path above with the user's session.
2. Client inserts the metadata row (`listing_media`, `message_attachments`,
   `company_documents`, `applicant_cvs`, `support_attachments`). The trigger
   verifies the object exists in the right bucket and the path matches the
   owning entity (`check` constraints), then enforces limits (5 new images /
   1 video of at most 30 seconds, 10 attachments per message, 10 CVs per user).
   Images and videos already stored stay in place.
3. Deleting a metadata row (or deleting a message for everyone) enqueues the
   object in `private.storage_cleanup_queue`; the storage-cleanup Edge
   Function removes it through the Storage API.

## Rules and caveats

* Public buckets are served by URL without RLS. Only non-sensitive media goes
  there, and file names must be random UUIDs. Images of draft or suspended
  listings remain reachable by anyone who already knows the URL until the
  cleanup job removes them. Use a private bucket with signed URLs if that is
  unacceptable.
* Private documents (company documents, chat files, CVs, support files) are
  never public; access is evaluated per request by RLS.
* Bucket-level `file_size_limit` / `allowed_mime_types` are enforced by the
  Storage API. Project-wide upload limits (Free plan: 50 MB) can be lower than
  the 100 MB video limit; check Storage settings.
* MIME types are client-declared. Recommended Edge Function / webhook work:
  magic-byte verification, EXIF/GPS stripping for images, malware scanning
  for documents, video transcoding and thumbnails.
* Company documents cannot be overwritten (no update policy) and only the
  administrator can delete them, so evidence is preserved.
