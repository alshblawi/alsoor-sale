# Signup email code

The Flutter app confirms a new account with a 6-digit code through Supabase `verifyOTP` (`type: signup`). Password reset is unchanged and still uses the reset link.

The published app, and any build already in the store, still expects the Confirm signup email to contain a confirmation link. Do not change that template until a Flutter version with this screen is released and the upgrade has been checked.

## After that release

In the Supabase dashboard:

1. Open Authentication → Email Templates → Confirm signup.
2. Replace the confirmation link with `{{ .Token }}`.
3. Leave the Reset password template as it is.

Do this by hand. Do not apply it from the app, a migration, or a script.

Until that switch, a new build still accepts the existing confirmation link on this device. The verification screen accepts a 6-digit code and also tells the person to open a confirmation link when that is what the email contains.

The prepared template is `supabase/templates/confirmation.html`. It uses `{{ .Token }}` and says the code expires in one hour, matching `otp_expiry = 3600` in `supabase/config.toml`. Copy it into Confirm signup only after the compatible iOS version is released. Do not change the Reset password template.

## What stays the same

- Sign-in, password reset, and the reset email template.
- One account per email. An existing address is not registered again.
- A correct code keeps the session. An old confirmation link does not sign that person out. A link opened while signed out still confirms the address, signs out, and asks the person to sign in. That is what the published iOS build expects.

The currently published iOS version does not read a token-only Confirm signup email. It still needs the confirmation link. An App Store update is required before the hosted template is switched. The file `supabase/templates/confirmation.html` is already prepared with `{{ .Token }}` only. The Reset password template stays link-based with `{{ .ConfirmationURL }}`. This change does not modify the live template.
- Resend waits 60 seconds and stops after five extra sends. Five wrong codes lock the boxes until a new code is sent.
