/// Published English legal text for ALSOOR.
///
/// The same wording is shown in Arabic and English. [termsVersion] and
/// [privacyVersion] are the values stored when a new account is created.
/// They are not a company registration number.
abstract final class LegalDocuments {
  static const termsVersion = '2026-11-07';
  static const privacyVersion = '2026-11-07';

  static const terms =
      '''
ALSOOR Terms of Service
Version $termsVersion

These terms apply to your use of ALSOOR, a classifieds marketplace for Kuwait and the other GCC countries, on the mobile app and the website. They describe how accounts, listings, and messages work. They are not a company registration and they do not promise a particular legal result. No commercial registration number, registered office, or court is stated here, because none is published in the app.

Accounts. You need an account to publish, follow, message, or contact support. Registration asks for your name, email address, and password, and for your agreement to these terms and the Privacy Policy. That agreement is off until you turn it on. It is recorded with these document versions and the time the account is created. Existing accounts are not asked to register again. You are responsible for activity under your account, including keeping the sign-in details private. One person should not open an account for someone else without authority.

Listings. Publishing a listing does not charge a listing fee in the app. A published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age. A listing that was removed, sold, or moderated is not shown as a public ad. Photos and the description must relate to what is offered. A listing video must be 30 seconds or shorter. Active listings are not limited by account type. A company listing still requires an approved company. Drafts and listings that are no longer active stay on the account.

Prohibited content. Do not list anything illegal, stolen, unsafe, or misleading. Do not impersonate another person or company. Do not use a listing to collect money or information under false pretences. Do not post content you do not have the right to share. Information you publish should be accurate to the best of your knowledge.

Sellers. Describe the item honestly, set a price you mean, and publish a phone number only if you want people to see it. You choose whether to answer a chat, a call, or a WhatsApp message. You are responsible for the item you offer and for arranging a safe handover.

Buyers. You deal with the seller directly. Agree the item, the price, the place, and the payment between yourselves. Check what you are buying before you complete a handover. A conversation, a phone number, or a follow is not a promise to buy or sell. ALSOOR is not a party to that handover.

No guarantee of transactions. ALSOOR does not guarantee that a listing is accurate, that a person will reply, that a meeting is safe, or that a sale will be completed.

Messages. A conversation belongs to the people in it. Hiding a conversation removes it from your own chat list. It does not delete the other person's messages.

Moderation. ALSOOR may review listings and accounts. A listing can be hidden, and an account can be suspended or banned, when these terms are broken or when a report needs review. Moderation does not mean that every listing has been checked, and it does not mean that an unchecked listing is approved.

Support, deletion, and your rights. Use Technical support inside the app when you need help with the service. You can stop using the app at any time. You can ask Technical support to request account deletion, and the account settings can delete the signed-in account after the password is confirmed again. You can update the profile details the app lets you edit and turn notifications off. These terms do not name a court, a registration authority, or a company number, because none is published in the app. The laws that apply are those of the place where you use the service, without ALSOOR claiming a specific forum.

These terms are shown in the app and on the website and may be updated. A new account is created only after the terms then shown are accepted.
''';

  static const privacy =
      '''
ALSOOR Privacy Policy
Version $privacyVersion

This policy describes the information ALSOOR stores so the classifieds marketplace can work in Kuwait and the other GCC countries. It does not add a legal guarantee beyond what the service actually does. Privacy questions go to Technical support inside the app. No separate privacy email address, postal address, or regulator is published here.

Account information. Registration stores your name, email address, and chosen language. The password is handled by the sign-in service and is not shown in the app. When you accept the Terms of Service and this policy, the service stores the document versions and the time of that acceptance. The account also stores the status needed to sign in, such as whether the account is active or restricted.

Listing images, videos, and locations. A listing stores the title, description, price, category, and country or city you choose. Photos and an optional video are stored so they can be shown on the listing. A new listing video must be 30 seconds or shorter. Videos already stored stay available. If you drop a map pin, the latitude and longitude are stored. If you do not set a pin, no map location is stored for that listing.

Messages and support. Messages between users are stored with the conversation, including the text and the time they were sent. The service can also store image, video, document, and voice attachments on a message. Support tickets and the replies in them are stored with your account, including the issue type an administrator assigns. A new ticket or reply is delivered to the support inbox. Following someone is not required before a conversation. Hiding a conversation hides it for you only.

Contact numbers and visibility. A phone number on a listing is stored when you enter it. It is shown to people viewing that listing only if you agree to publish it. Your private contact settings are not the same thing as that published number. You can turn chat off for your account. A person who is blocked cannot message you.

Notifications. The app can ask for permission to use the photo library, camera, microphone, and location when you add a listing, and for notifications when you allow alerts. In-app and push alerts can be turned on or off in Notification settings. A new follower, a new message, and support replies can create a notification when alerts are on. A support ticket or message from you can notify the administrator so it can be answered. You can refuse notification permission and still use the rest of the app.

Storage and security. Account, listing, message, and file data are stored by the sign-in and database service configured for the app. Access to private rows is limited by account rules: guests can read public active listings, and private items such as messages require the signed-in participant. No method of storage is perfectly secure, and this policy does not promise that unauthorised access can never happen.

Retention and deletion. Information is kept while the account and the related listing or conversation exist. You can ask Technical support in the app to request account deletion. When a deletion request is recorded, it is scheduled for 14 days and can be cancelled while it is still pending. The account settings can delete the signed-in account after the password is confirmed again. Deleting the account removes the sign-in record and the profile. Personal listings, follows, favorites, notifications, blocks, and support tickets stored on that account are removed with the profile. A listing filed for a company moves to that company's owner. Messages already sent remain in the other person's conversation, and the sender reference is cleared. An account that owns a company is not deleted while that company still exists.

Your privacy rights. You can see and update the profile details the app lets you edit, turn notifications off, unpublish a contact number on a listing you control, unfollow someone, hide a conversation from your own list, and ask Technical support about the information held for your account. ALSOOR does not sell your information as a product of this app.

Third-party services. Sign-in, database storage, and file storage, and push delivery are provided by the services configured for the app. Maps directions open in the maps application you choose. Calls and WhatsApp open in those apps when you tap them, using a number the seller published. Those services have their own policies.
''';
}
