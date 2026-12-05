# Kuwait phone authentication

The app and website open the phone flow when their phone-auth flags are enabled.
Email sign-in remains available for current accounts. Signed-in users can link
a verified phone under account settings and keep the same account and password.
Password recovery requests a code only for an existing Auth account.

Keep the app and website flags off until the release checks pass:

1. In an isolated Supabase environment, enable phone sign-up and require SMS
   confirmation. Confirm unverified accounts cannot sign in.
2. Deploy `send-kwt-otp` and configure the signed Send SMS Hook. Keep
   `KWTSMS_LIVE` unset for queue-only testing. A test queue entry confirms
   acceptance by kwtSMS.
3. When the approved transactional sender is ready, set `KWTSMS_SENDER`
   and enable `KWTSMS_LIVE`. Verify real signup, password sign-in without a
   new SMS, password recovery, and linking to an existing email account.
   Verify incorrect codes and that an unknown recovery number creates no user.
4. Enable `KUWAIT_PHONE_AUTH` in the Flutter build and
   `NEXT_PUBLIC_KUWAIT_PHONE_AUTH` in the website build.
