-- Local until deployed. Adds GIF to the private official-stories bucket.
-- Existing objects are not rewritten. WebM stays excluded because iOS
-- AVPlayer cannot decode it. HEIC is converted to JPEG before upload.

update storage.buckets
set allowed_mime_types = array[
  'image/jpeg',
  'image/png',
  'image/webp',
  'image/gif',
  'video/mp4',
  'video/quicktime'
]
where id = 'official-stories';
