// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'ALSOOR SALE';

  @override
  String get navHome => 'Home';

  @override
  String get navCategories => 'Categories';

  @override
  String get navAddAd => 'Add Ad';

  @override
  String get navChats => 'Chats';

  @override
  String get navProfile => 'Profile';

  @override
  String get homeHeadline => 'With ALSOOR, Your Ad Is Easier!';

  @override
  String get homeSubheadline => 'Featured ads selected for you';

  @override
  String get searchHint => 'Search cars, apartments, phones…';

  @override
  String get searchTitle => 'Search';

  @override
  String get searchEmptyTitle => 'Find what you need';

  @override
  String get searchEmptyMessage =>
      'Type a keyword to search ads across every category.';

  @override
  String get searchNoResultsTitle => 'No results';

  @override
  String searchNoResultsMessage(String query) {
    return 'We couldn\'t find ads matching “$query”.';
  }

  @override
  String get clearSearch => 'Clear search';

  @override
  String get sectionCategories => 'Categories';

  @override
  String get sectionNewestAds => 'Newest ads';

  @override
  String get sectionRecommendedAds => 'Recommended for you';

  @override
  String get sectionPinnedListings => 'Pinned Listings';

  @override
  String get sectionServicesContracting => 'Services & Contracting';

  @override
  String get seeAll => 'See all';

  @override
  String get newestEmptyTitle => 'No ads yet';

  @override
  String get newestEmptyMessage =>
      'New listings will appear here as soon as they\'re posted.';

  @override
  String get recommendedEmptyTitle => 'No recommendations yet';

  @override
  String get recommendedEmptyMessage =>
      'Browse categories and we\'ll tailor suggestions for you.';

  @override
  String get categoryVehicles => 'Vehicles';

  @override
  String get categoryRealEstate => 'Real Estate';

  @override
  String get categoryElectronics => 'Electronics';

  @override
  String get categoryContracting => 'Contracting';

  @override
  String get categoryServices => 'Services';

  @override
  String get categoryCamping => 'Camping';

  @override
  String get categorySports => 'Sports';

  @override
  String get categoryAnimals => 'Animals';

  @override
  String get categoryFashionFamily => 'Fashion';

  @override
  String get categoryChildrensToys => 'Children\'s Toys';

  @override
  String get categoryGames => 'Games';

  @override
  String get categoryAgriculture => 'Agriculture, Nurseries & Gardens';

  @override
  String get categoryGifts => 'Gifts';

  @override
  String get categoryFurniture => 'Furniture';

  @override
  String get categoryJobs => 'Jobs';

  @override
  String get categoryEducation => 'Education';

  @override
  String get categoryMiscellaneous => 'Miscellaneous';

  @override
  String get categoriesTitle => 'Categories';

  @override
  String categoriesSubtitle(int count) {
    return 'Explore $count categories';
  }

  @override
  String categoryEmptyTitle(String category) {
    return 'No ads in $category yet';
  }

  @override
  String get categoryEmptyMessage =>
      'Be the first to post an ad in this category.';

  @override
  String get categoryNotFound => 'This category doesn\'t exist.';

  @override
  String get postAd => 'Post an ad';

  @override
  String get addAdTitle => 'Post your ad';

  @override
  String get addAdSubtitle => 'Publish your listing in a few simple steps.';

  @override
  String get addAdStepCategory => 'Choose a category';

  @override
  String get addAdStepDetails => 'Add photos, price and details';

  @override
  String get addAdStepPublish => 'Publish and chat with buyers';

  @override
  String get addAdStart => 'Get started';

  @override
  String get addAdSelectCategory => 'Select a category';

  @override
  String get comingSoon => 'This feature is coming soon.';

  @override
  String get chatsTitle => 'Chats';

  @override
  String get chatsEmptyTitle => 'No conversations yet';

  @override
  String get chatsEmptyMessage =>
      'When you contact someone or receive a message, it will appear here.';

  @override
  String get chatHint => 'Message';

  @override
  String get chatSending => 'Sending';

  @override
  String get chatSendFailed => 'Message was not sent.';

  @override
  String get leaveDraftTitle => 'Leave this screen?';

  @override
  String get leaveDraftBody => 'Your unsaved text will be lost.';

  @override
  String get leaveDraftStay => 'Stay';

  @override
  String get leaveDraftLeave => 'Leave';

  @override
  String get chatEarlier => 'Earlier messages';

  @override
  String get chatSend => 'Send';

  @override
  String get chatThreadEmpty => 'Send a message to start the conversation.';

  @override
  String get chatAttachment => 'Attachment';

  @override
  String get chatConversation => 'Conversation';

  @override
  String get chatTyping => 'Typing...';

  @override
  String get chatOnline => 'Online';

  @override
  String get chatOffline => 'Offline';

  @override
  String chatLastSeen(String time) {
    return 'Last seen $time';
  }

  @override
  String get chatAdd => 'New chat';

  @override
  String get chatDelete => 'Delete conversation';

  @override
  String get chatDeleteTitle => 'Delete this conversation?';

  @override
  String get chatDeleteBody =>
      'It disappears from your chats. The other person keeps the messages.';

  @override
  String get chatDeleteFailed => 'Could not delete the conversation.';

  @override
  String get chatBlock => 'Block';

  @override
  String get chatUnblock => 'Unblock';

  @override
  String get chatBlocked =>
      'You blocked this person. Messages stay closed until you unblock them.';

  @override
  String get chatBlockFailed => 'Could not update the block.';

  @override
  String get chatBlockTitle => 'Block this person?';

  @override
  String get chatBlockBody =>
      'You will not be able to message each other. Existing messages stay in the conversation.';

  @override
  String get chatMessagingClosed => 'Messages are closed.';

  @override
  String get reportListing => 'Report listing';

  @override
  String get reportUser => 'Report user';

  @override
  String get reportDetails => 'Details (optional)';

  @override
  String get reportSubmit => 'Submit report';

  @override
  String get reportSent => 'Report sent. A moderator can review it.';

  @override
  String get reportAlready => 'You already reported this.';

  @override
  String get reportFailed => 'Could not send the report. Try again.';

  @override
  String get reportSignInTitle => 'Sign in to report';

  @override
  String get reportSignInBody =>
      'Sign in to send this report. You will return to the listing.';

  @override
  String get reportReasonSpam => 'Spam';

  @override
  String get reportReasonFraud => 'Fraud';

  @override
  String get reportReasonProhibited => 'Prohibited item';

  @override
  String get reportReasonOffensive => 'Offensive';

  @override
  String get reportReasonHarassment => 'Harassment';

  @override
  String get reportReasonCategory => 'Wrong category';

  @override
  String get reportReasonDuplicate => 'Duplicate';

  @override
  String get reportReasonMisleading => 'Misleading';

  @override
  String get reportReasonOther => 'Other';

  @override
  String get blockedUsers => 'Blocked Users';

  @override
  String get blockedUsersEmpty => 'You have not blocked anyone.';

  @override
  String get blockedUsersFailed => 'Could not load blocked users. Try again.';

  @override
  String get chatPreviewEmpty => 'No messages yet';

  @override
  String get chatSearchHint => 'Search by name';

  @override
  String get chatSearchEmpty => 'No matching people';

  @override
  String get sellerFollow => 'Follow';

  @override
  String get sellerUnfollow => 'Unfollow';

  @override
  String sellerFollowers(int count) {
    return '$count followers';
  }

  @override
  String get sellerFollowFailed => 'Could not update following. Try again.';

  @override
  String get sellerUnavailable => 'This profile is not available.';

  @override
  String get sellerListings => 'Listings';

  @override
  String get sellerListingsEmpty => 'No public listings yet.';

  @override
  String get browseAds => 'Browse ads';

  @override
  String get profileTitle => 'Profile';

  @override
  String get profileGuest => 'Guest';

  @override
  String get profileGuestSubtitle =>
      'Sign in to manage your ads, favorites and messages.';

  @override
  String get profileVerified => 'Verified';

  @override
  String get profileEdit => 'Edit Profile';

  @override
  String get profileSave => 'Save';

  @override
  String get listingReactionOwn => 'You can\'t react to your own listing.';

  @override
  String get listingReactionFailed =>
      'Could not update the reaction. Try again.';

  @override
  String get listingLikeOnce => 'A like is permanent and cannot be removed.';

  @override
  String get remoteMaintenance =>
      'ALSOOR is under maintenance. Please try again soon.';

  @override
  String get adminRemoteConfig => 'Remote app';

  @override
  String get adminRemoteConfigHelp =>
      'These switches change content the installed app already knows how to show. They do not download or run new code.';

  @override
  String get adminRemoteSaved => 'Remote settings saved.';

  @override
  String get adminShowHomeSlogan => 'Show Homepage Slogan';

  @override
  String get adminRemoteAnnouncement => 'Announcement';

  @override
  String get adminRemotePromo => 'Promotion';

  @override
  String get adminRemoteHidden => 'Hidden categories, sections, and features';

  @override
  String get profileEditSaved => 'Profile updated.';

  @override
  String get profileEditFailed => 'Could not update your profile. Try again.';

  @override
  String get profileBio => 'Bio';

  @override
  String get profileBioTooLong => 'Bio must be 500 characters or fewer.';

  @override
  String get profilePhoto => 'Profile photo';

  @override
  String get profilePhotoTooLarge => 'This photo is larger than 2 MB.';

  @override
  String get profileMyListings => 'My Listings';

  @override
  String get profileFollowers => 'Followers';

  @override
  String get profileRating => 'Rating';

  @override
  String get profileLikes => 'Likes';

  @override
  String get profileNoRatings => 'No ratings yet';

  @override
  String get profileFollowing => 'Following';

  @override
  String get profileSavedSearches => 'Saved Searches';

  @override
  String get profileSavedEmptyTitle => 'No saved searches';

  @override
  String get profileSavedEmptyMessage => 'Searches you save will appear here.';

  @override
  String get profileSavedDelete => 'Delete';

  @override
  String get profileSavedDeleteConfirm => 'Delete this saved search?';

  @override
  String get profileAccountSettings => 'Account Settings';

  @override
  String get signIn => 'Sign in';

  @override
  String get profileGuestSignIn => 'Sign In';

  @override
  String get profileGuestCreateAccount => 'Create Account';

  @override
  String get myAds => 'My ads';

  @override
  String get favorites => 'Favorites';

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get language => 'Language';

  @override
  String get changeLanguage => 'Change language';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageArabic => 'العربية';

  @override
  String get about => 'About ALSOOR';

  @override
  String version(String version) {
    return 'Version $version';
  }

  @override
  String get notFoundTitle => 'Page not found';

  @override
  String get notFoundMessage => 'The page you\'re looking for doesn\'t exist.';

  @override
  String get backToHome => 'Back to home';

  @override
  String get authSignInTitle => 'Sign in';

  @override
  String get authRegisterTitle => 'Create account';

  @override
  String get authFullName => 'Full name';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authConfirmPassword => 'Confirm password';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authCreateAccount => 'Create an account';

  @override
  String get authHaveAccount => 'Already have an account? Sign in';

  @override
  String get authRegisterAction => 'Create account';

  @override
  String get authConsentLead => 'I agree to the ';

  @override
  String get authConsentMiddle => ' and ';

  @override
  String get authConsentEnd => '.';

  @override
  String get authTermsLink => 'Terms of Service';

  @override
  String get authPrivacyLink => 'Privacy Policy';

  @override
  String get authLegalConsentRequired =>
      'Agree to the Terms of Service and Privacy Policy to create an account.';

  @override
  String get authPasswordHelper =>
      'At least 6 characters. Letters, numbers, or both.';

  @override
  String get authForgotTitle => 'Reset password';

  @override
  String get authForgotMessage =>
      'Enter your email and we\'ll send a link to choose a new password.';

  @override
  String get authSendResetLink => 'Send reset link';

  @override
  String get authResetEmailSent =>
      'Check your email for a reset link, then open it on this device.';

  @override
  String get authVerifyTitle => 'Confirm your email';

  @override
  String authVerifyMessage(String email) {
    return 'We sent a confirmation email to $email.';
  }

  @override
  String get authVerifyMessageNoEmail =>
      'Check your email for the ALSOOR confirmation.';

  @override
  String get authResendEmail => 'Resend email';

  @override
  String get authResendSent => 'A new confirmation email was sent.';

  @override
  String get authOtpLabel => 'Verification code';

  @override
  String get authOtpVerify => 'Confirm code';

  @override
  String get authVerifyLinkHint =>
      'If the email shows a 6-digit code, enter it below. That code expires in one hour. If it shows a confirmation link, open the link on this device.';

  @override
  String get authOtpInvalid =>
      'That code is incorrect. Check the digits and try again.';

  @override
  String get authOtpExpired => 'That code has expired. Request a new one.';

  @override
  String get authOtpUsed => 'That code was already used. Request a new one.';

  @override
  String get authChangeEmail => 'Change email';

  @override
  String authResendIn(int seconds) {
    return 'Resend in ${seconds}s';
  }

  @override
  String get authBackToSignIn => 'Back to sign in';

  @override
  String get authResetTitle => 'Choose a new password';

  @override
  String get authResetMessage => 'Enter a new password for your account.';

  @override
  String get authUpdatePassword => 'Update password';

  @override
  String get authSignOut => 'Sign out';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountDeleteTitle => 'Delete account?';

  @override
  String get accountDeleteBody =>
      'This permanently deletes the account and cannot be undone.';

  @override
  String get accountDeleteNoteListings =>
      'Personal listings, follows, and favorites are removed.';

  @override
  String get accountDeleteNoteCompany =>
      'Company listings move to the company owner.';

  @override
  String get accountDeleteNoteMessages =>
      'Messages you sent stay, without your name.';

  @override
  String get accountDeleteNoteBlocked =>
      'A company owner or the administrator is not deleted.';

  @override
  String get accountDeletePassword => 'Password';

  @override
  String get accountDeleteFailed => 'Could not delete the account.';

  @override
  String get accountDeleteOwnsCompany =>
      'This account owns a company, so it was not deleted.';

  @override
  String get accountDeleteIsAdmin =>
      'The administrator account was not deleted.';

  @override
  String get accountDeleteSucceeded => 'The account was deleted.';

  @override
  String get subcategoryAll => 'All';

  @override
  String get attributeOther => 'Other';

  @override
  String get authSignOutTitle => 'Sign out?';

  @override
  String get authSignOutMessage =>
      'You\'ll need to sign in again to post ads, chat, or open private account pages.';

  @override
  String get authCancel => 'Cancel';

  @override
  String get authRequiredTitle => 'Sign in required';

  @override
  String get addAdAuthMessage => 'Sign in to post an ad.';

  @override
  String get chatsAuthMessage => 'Sign in to read and send messages.';

  @override
  String get authCallbackTitle => 'Finishing sign-in';

  @override
  String get authCallbackMessage => 'Confirming your link with ALSOOR.';

  @override
  String get authCallbackMissing =>
      'This screen opens from an email link. Request a new one if it didn\'t arrive.';

  @override
  String get authCallbackFailed => 'This link could not be confirmed.';

  @override
  String get authEmailVerified => 'Email verified';

  @override
  String get authEmailNotVerified => 'Email not verified';

  @override
  String get authAccountRestricted => 'Account restricted';

  @override
  String get authAccountRestrictedMessage =>
      'Suspended or banned accounts can\'t post ads or use chats.';

  @override
  String get authProfileUnavailable => 'Your profile isn\'t available yet.';

  @override
  String get authRetry => 'Try again';

  @override
  String get authNotConfigured =>
      'Sign-in isn\'t available in this build. Supabase credentials were not provided.';

  @override
  String get authInvalidCredentials => 'Email or password is incorrect.';

  @override
  String get authEmailNotConfirmed => 'Confirm your email before signing in.';

  @override
  String get authEmailInUse =>
      'An account with this email already exists. Sign in or reset your password.';

  @override
  String get authWeakPassword =>
      'Use at least 10 characters with upper and lower case letters and a number.';

  @override
  String get authRateLimited => 'Too many attempts. Try again later.';

  @override
  String get authNetwork =>
      'Couldn\'t reach ALSOOR. Check your connection and try again.';

  @override
  String get authSessionExpired => 'Your session expired. Sign in again.';

  @override
  String get authSamePassword => 'Choose a password you haven\'t used before.';

  @override
  String get authLinkExpired => 'This link has expired. Request a new one.';

  @override
  String get authSameDevice =>
      'Open the link on the same device that requested it.';

  @override
  String get authSignupDisabled =>
      'New accounts are not being accepted right now.';

  @override
  String get authGenericError => 'Something went wrong. Try again.';

  @override
  String get authNameRequired => 'Enter your name.';

  @override
  String get authNameTooLong => 'Name must be 80 characters or fewer.';

  @override
  String get authEmailRequired => 'Enter your email.';

  @override
  String get authEmailInvalid => 'Enter a valid email address.';

  @override
  String get authPasswordRequired => 'Enter a password.';

  @override
  String get authPasswordTooShort => 'Password must be at least 6 characters.';

  @override
  String get authPasswordComplexity => 'Use letters, numbers, or both.';

  @override
  String get authPasswordMismatch => 'Passwords do not match.';

  @override
  String get authShowPassword => 'Show password';

  @override
  String get authHidePassword => 'Hide password';

  @override
  String get addAdFieldTitle => 'Title';

  @override
  String get addAdFieldDescription => 'Description';

  @override
  String get addAdFieldPrice => 'Price (KWD)';

  @override
  String get addAdPriceHelper => 'Enter the price in Kuwaiti dinars.';

  @override
  String get addAdFieldCountry => 'Country';

  @override
  String get addAdFieldLocation => 'Location';

  @override
  String get fieldRequired => 'Required';

  @override
  String get fieldOptional => 'Optional';

  @override
  String get addAdSectionCategory => 'Category';

  @override
  String get addAdFieldSubcategory => 'Subcategory';

  @override
  String get addAdFieldMap => 'Map pin';

  @override
  String get addAdSectionDetails => 'Details';

  @override
  String get addAdSectionLocation => 'Country and location';

  @override
  String get addAdSectionContact => 'Contact';

  @override
  String get addAdAddPhoto => 'Add a photo';

  @override
  String get addAdChangePhoto => 'Change photo';

  @override
  String get addAdPublish => 'Publish listing';

  @override
  String get addAdPublishing => 'Publishing…';

  @override
  String get addAdPublished => 'Your ad is published.';

  @override
  String get addAdRetry => 'Try again';

  @override
  String get addAdCategoryRequired => 'Choose a category.';

  @override
  String get addAdTitleInvalid => 'Title must be 3 to 120 characters.';

  @override
  String get addAdDescriptionInvalid =>
      'Enter a description of up to 5000 characters.';

  @override
  String get addAdPriceInvalid => 'Enter a price from 0 to 999999999.999 KWD.';

  @override
  String get addAdCountryRequired => 'Choose a country.';

  @override
  String get addAdLocationRequired => 'Choose a location.';

  @override
  String get addAdImageRequired => 'Add a photo.';

  @override
  String get addAdImageTooLarge => 'Photos must be 8 MB or smaller.';

  @override
  String get addAdImageType => 'Use a JPEG, PNG, WebP, or HEIC photo.';

  @override
  String get addAdPhotoUnavailable => 'The photo could not be opened.';

  @override
  String get addAdAttributeRequired => 'This field is required.';

  @override
  String get addAdMissingFields => 'Complete the following fields:';

  @override
  String get vehicleModel => 'Car model';

  @override
  String get addAdAttributeInvalid => 'Enter a valid value.';

  @override
  String get addAdNotConfigured =>
      'Posting isn\'t available in this build. Supabase credentials were not provided.';

  @override
  String get addAdNotSignedIn => 'Sign in to publish an ad.';

  @override
  String get addAdDuplicate =>
      'You already have an ad with this title and description.';

  @override
  String get addAdLimit => 'The active listing limit has been reached.';

  @override
  String get addAdLocationMismatch =>
      'That location is not in the selected country.';

  @override
  String get addAdCategoryUnavailable => 'This category is not available.';

  @override
  String get addAdMissingAttribute =>
      'Fill in the required details for this category.';

  @override
  String get addAdRateLimited =>
      'Too many ads were posted just now. Try again later.';

  @override
  String get addAdRestricted => 'This account cannot publish ads.';

  @override
  String get addAdNetwork => 'Check your connection and try again.';

  @override
  String get addAdImageRejected =>
      'Use a JPEG, PNG, WebP, or HEIC photo of 8 MB or less.';

  @override
  String get addAdMediaRejected =>
      'The photo or video was rejected. Check the type and size, then try again.';

  @override
  String get addAdFailed => 'The ad could not be published. Try again.';

  @override
  String get addAdAddMorePhotos => 'Add more photos';

  @override
  String get addAdTakePhoto => 'Take a photo';

  @override
  String get addAdAddVideo => 'Add a video';

  @override
  String get addAdRecordVideo => 'Record a video';

  @override
  String get addAdChangeVideo => 'Change video';

  @override
  String get addAdRemoveMedia => 'Remove';

  @override
  String get addAdPhotosHelper => 'Add 1 to 5 photos. One video is optional.';

  @override
  String addAdPhotoCount(int count) {
    return '$count of 5 photos';
  }

  @override
  String get addAdTooManyPhotos => 'Maximum 5 images per listing.';

  @override
  String get addAdVideoTooLarge => 'Videos must be 100 MB or smaller.';

  @override
  String get addAdVideoType => 'Use an MP4 or MOV video.';

  @override
  String get addAdVideoTooLong => 'Maximum video duration is 30 seconds.';

  @override
  String get addAdVideoUnavailable => 'The video could not be opened.';

  @override
  String get addAdPermissionDenied =>
      'Allow photo, camera, or microphone access in Settings to add media.';

  @override
  String get addAdOpenSettings => 'Open Settings';

  @override
  String addAdUploadProgress(int completed, int total) {
    return 'Uploading $completed of $total';
  }

  @override
  String get addAdMapTitle => 'Map location';

  @override
  String get addAdMapHelper =>
      'Search for an address, use your current location, or tap the map. The pin is optional.';

  @override
  String get addAdAddressLabel => 'Address';

  @override
  String get addAdAddressHint => 'Search in Arabic or English';

  @override
  String get addAdAddressNoResults => 'No matching addresses.';

  @override
  String get addAdAddressFailed =>
      'Address search is unavailable. You can still drop a pin on the map.';

  @override
  String get addAdUseLocation => 'Current location';

  @override
  String get addAdClearPin => 'Remove pin';

  @override
  String get addAdLocationDenied =>
      'Allow location access to use your current position. You can still drop a pin on the map.';

  @override
  String get addAdLocationUnavailable =>
      'Current location is unavailable. Drop a pin on the map instead.';

  @override
  String get listingPriceOnRequest => 'Price on Request';

  @override
  String get listingPriceNotSpecified => 'Price not specified';

  @override
  String get listingNotFoundTitle => 'Ad unavailable';

  @override
  String get listingNotFoundMessage => 'This ad is no longer published.';

  @override
  String get similarListings => 'Similar Listings';

  @override
  String get listingVideoLabel => 'Video';

  @override
  String get listingPlayVideo => 'Play video';

  @override
  String get listingPauseVideo => 'Pause video';

  @override
  String listingPhotoCount(int current, int total) {
    return '$current of $total';
  }

  @override
  String get adsLoadFailedTitle => 'Ads could not be loaded';

  @override
  String get adsLoadFailedMessage => 'Check your connection and try again.';

  @override
  String get adsLoadQuotaMessage =>
      'The listings are still saved. Supabase has reached its free-plan data limit, so ads cannot be loaded until that limit resets.';

  @override
  String get menuOpen => 'Menu';

  @override
  String get menuClose => 'Close menu';

  @override
  String get menuGuestHint =>
      'Sign in to open favorites, ads, follows, notifications, and support.';

  @override
  String get menuAbout => 'About us';

  @override
  String get menuDeveloper => 'About the developer';

  @override
  String get menuDeveloperTitle => 'About the developer';

  @override
  String get menuDeveloperName => 'عبدالرحمن الشبلاوي';

  @override
  String get menuDeveloperApp => 'السور | ALSOOR';

  @override
  String get menuDeveloperRole => 'Developer of ALSOOR | السور';

  @override
  String get menuDeveloperWebsite => 'https://vyron.me';

  @override
  String get menuDeveloperBody =>
      'The ALSOOR project started from an ambitious vision to offer a modern, complete buying and selling experience that brings together ease of use, professional design, and modern technology.\n\nThe developer عبدالرحمن الشبلاوي seeks to build innovative digital solutions, with a focus on quality, performance, and continually improving the user experience.\n\nFrom a simple idea to a platform with a large ambition.';

  @override
  String get menuAboutTitle => 'About ALSOOR';

  @override
  String get menuAboutBody =>
      'About ALSOOR\nALSOOR is a classifieds marketplace for people and businesses. It is a place to browse public listings, publish your own, and reach the other person inside the app. Public listings are shown in the marketplace.\n\nHow it works\nBuyers look through what is offered. Sellers describe what they have. ALSOOR provides the listing, the conversation, and the account. It does not buy or sell the items, and it does not hold payment for them.\n\nFree listings\nPublishing a listing does not charge a listing fee in the app. Publishing is not limited by the number of active listings. A company listing still requires an approved company.\n\nListing duration\nA published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age.\n\nCategories\nEvery listing belongs to one of sixteen categories: Vehicles, Real Estate, Electronics, Contracting, Services, Camping, Sports, Animals, Fashion, Children\'s Toys, Agriculture, Nurseries & Gardens, Gifts, Furniture, Jobs, Education, or Miscellaneous.\n\nCommunication\nA signed-in user can message another signed-in user from a listing or from that person\'s profile. Following is not required. A published phone number can be used to call or open WhatsApp. Guests can browse. Posting, following, and messaging require an account.\n\nSafety and moderation\nA listing is public only while it is active. ALSOOR can hide a listing or suspend an account that breaks the terms, including fraudulent or prohibited content. Favorites, follows, and messages stay with the account that created them. The app is available in Arabic and English, and in a light, dark, or system appearance.\n\nSupport and privacy\nQuestions, privacy requests, and account help go to Technical support inside the app. ALSOOR has not published a company registration number or a postal address here.';

  @override
  String get menuFollows => 'Followers and following';

  @override
  String get menuFollowers => 'Followers';

  @override
  String get menuFollowing => 'Following';

  @override
  String get menuFollowersEmpty => 'No followers yet.';

  @override
  String get menuFollowingEmpty => 'You are not following anyone yet.';

  @override
  String get menuProfileUnavailable => 'Profile unavailable';

  @override
  String get menuCompanyUnavailable => 'Company unavailable';

  @override
  String get menuNotifications => 'Notifications';

  @override
  String get menuNotificationsHistory =>
      'Read and unread notifications stay in this list.';

  @override
  String get menuNotificationsEmptyTitle => 'No notifications';

  @override
  String get menuNotificationsEmptyMessage =>
      'Listing updates, messages, and support replies will appear here.';

  @override
  String get menuNotificationFallback => 'Notification';

  @override
  String get menuMarkAllRead => 'Mark all as read';

  @override
  String get noticeDelete => 'Delete';

  @override
  String get noticeDeleteAll => 'Delete all';

  @override
  String get noticeDeleteAllTitle => 'Delete all notifications?';

  @override
  String get noticeDeleteAllBody => 'This removes them from your account.';

  @override
  String get noticeDeleteFailed => 'Could not delete the notification.';

  @override
  String get menuNotificationSettings => 'Notification Settings';

  @override
  String get menuAllNotifications => 'All notifications';

  @override
  String get menuAllNotificationsOn =>
      'In-app alerts are on for every notification type.';

  @override
  String get menuAllNotificationsOff =>
      'In-app alerts are off for every notification type.';

  @override
  String get menuCategoryAlerts => 'Category alerts';

  @override
  String get menuCategoryAlertsUnavailable =>
      'Separate alerts for each category are not available. Preferences are stored by notification type, and there is no category setting to save.';

  @override
  String get menuWebQr => 'Web QR code';

  @override
  String get menuWebQrMissingTitle => 'No website address';

  @override
  String get menuWebQrMissingMessage =>
      'ALSOOR does not have a public website address configured, so there is no QR code to show.';

  @override
  String get menuSupport => 'Technical support';

  @override
  String get menuLiveSupport => 'Live Support';

  @override
  String get liveSupportOpening => 'Opening live support…';

  @override
  String get liveSupportUnavailable =>
      'Live support is not available until an official support account is designated.';

  @override
  String get liveSupportFailed => 'Could not open live support. Try again.';

  @override
  String get liveSupportSendFailed =>
      'The message could not be sent. It was not saved. Try again.';

  @override
  String get liveSupportMessageInvalid =>
      'The message is empty or longer than allowed.';

  @override
  String get liveSupportResolved =>
      'The issue is resolved. This conversation is closed and its history is kept.';

  @override
  String get liveSupportResolve => 'تم حل المشكلة';

  @override
  String get liveSupportResolveTitle => 'Close conversation';

  @override
  String get liveSupportResolveBody =>
      'Close this conversation after resolving the issue? The user will not be able to send new messages, and the history is kept.';

  @override
  String get liveSupportResolveFailed =>
      'The conversation could not be closed.';

  @override
  String get adminStartConversation => 'Start Conversation';

  @override
  String get menuSupportNew => 'New ticket';

  @override
  String get menuSupportSubject => 'Subject';

  @override
  String get menuSupportMessage => 'Message';

  @override
  String get menuSupportSend => 'Send';

  @override
  String get menuSupportSubjectInvalid =>
      'Enter a subject between 3 and 150 characters.';

  @override
  String get menuSupportMessageInvalid =>
      'Enter a message between 1 and 5,000 characters.';

  @override
  String get menuSupportEmptyTitle => 'No support tickets';

  @override
  String get menuSupportEmptyMessage =>
      'Start a conversation with ALSOOR. An administrator\'s reply appears in the same thread.';

  @override
  String get menuSupportRefreshHint =>
      'New messages appear here as they arrive.';

  @override
  String get menuSupportClose => 'Close ticket';

  @override
  String get menuSupportReopen => 'Reopen ticket';

  @override
  String get menuSupportYou => 'You';

  @override
  String get menuSupportStaff => 'ALSOOR support';

  @override
  String get menuSupportCustomer => 'Customer';

  @override
  String get menuSupportClosed => 'This ticket is closed.';

  @override
  String get menuSupportStatusOpen => 'Open';

  @override
  String get menuSupportStatusInProgress => 'In Progress';

  @override
  String get menuSupportStatusPending => 'Waiting for you';

  @override
  String get menuSupportStatusResolved => 'Resolved';

  @override
  String get menuSupportStatusClosed => 'Closed';

  @override
  String get supportCategoryHeading => 'Issue type';

  @override
  String get supportCategoryAccount => 'Account';

  @override
  String get supportCategoryListing => 'Listing';

  @override
  String get supportCategoryCompany => 'Company';

  @override
  String get supportCategoryChat => 'Chat';

  @override
  String get supportCategoryJobs => 'Jobs';

  @override
  String get supportCategorySafety => 'Safety';

  @override
  String get supportCategoryTechnical => 'Technical';

  @override
  String get supportCategoryOther => 'Other';

  @override
  String get menuTerms => 'Terms and conditions';

  @override
  String get menuTermsBody =>
      'These terms apply to your use of the ALSOOR app in GCC countries. They describe how accounts, listings, and messages work. They are not a company registration and they do not promise a particular legal result.\n\nAccount registration and eligibility. You need an account to publish, follow, message, or contact support. You provide a name, an email address, and a password. You must be able to form an agreement for the account you open. One person should not open an account for someone else without authority. You are responsible for activity under your account, including keeping the sign-in details private.\n\nUser responsibilities. Use the app lawfully. Do not interfere with other people, the service, or its security. Do not post content you do not have the right to share. Information you publish should be accurate to the best of your knowledge.\n\nFree listing rules and expiration. Publishing a listing does not charge a listing fee in the app. A published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age. A listing that was removed, sold, or moderated is not shown as a public ad.\n\nHow many ads you can have. Active listings are not limited by account type. A company listing still requires an approved company. Drafts and listings that are no longer active stay on the account.\n\nProhibited and fraudulent listings. Do not list anything illegal, stolen, unsafe, or misleading. Do not impersonate another person or company. Do not use a listing to collect money or information under false pretences. Photos, video, and the description must relate to what is offered.\n\nModeration and suspension. ALSOOR may review listings and accounts. A listing can be hidden, and an account can be suspended or banned, when these terms are broken or when a report needs review. Moderation does not mean that every listing has been checked, and it does not mean that an unchecked listing is approved.\n\nBuyers and sellers. You deal with each other. Agree the item, the price, the place, and the payment between yourselves. Check what you are buying or selling before you complete a handover. ALSOOR is not a party to that handover.\n\nNo guarantee of transactions. ALSOOR does not guarantee that a listing is accurate, that a person will reply, that a meeting is safe, or that a sale will be completed. A conversation, a phone number, or a follow is not a promise to buy or sell.\n\nIntellectual property. The ALSOOR name, app design, and software belong to their owners. You keep the rights in the text, photos, and video you submit, and you allow ALSOOR to store and display them so the listing, profile, and messages can work. Do not upload content that infringes someone else\'s rights.\n\nSuspension and termination. You can stop using the app at any time. ALSOOR can suspend or close an account that breaks these terms, is used for fraud, or creates a security risk. Closing an account does not by itself undo a message or a listing that other people already received, except where the service deletes or hides it.\n\nDisputes and applicable laws. Try to resolve a disagreement with the other person first. Use Technical support inside the app when you need help with the service. These terms do not name a court, a registration authority, or a company number, because none is published in the app. The laws that apply are those of the place where you use the service, without ALSOOR claiming a specific forum.\n\nThese terms are shown in the app and may be updated. Continuing to use the app after an update means you are using the terms then shown.';

  @override
  String get menuPrivacy => 'Privacy policy';

  @override
  String get menuPrivacyBody =>
      'This policy describes the information ALSOOR stores so the app can work. It does not add a legal guarantee beyond what the service actually does. Privacy questions go to Technical support inside the app. No separate privacy email address is published here.\n\nAccount information. Registration stores your name, email address, and chosen language. The password is handled by the sign-in service and is not shown in the app. The account also stores the status needed to sign in, such as whether the account is active or restricted.\n\nListing images, videos, and locations. A listing stores the title, description, price, category, and country or city you choose. Photos and an optional video are stored so they can be shown on the listing. If you drop a map pin, the latitude and longitude are stored. If you do not set a pin, no map location is stored for that listing.\n\nMessages and attachments. Messages between users are stored with the conversation, including the text and the time they were sent. The service can also store image, video, document, and voice attachments on a message. Support tickets and the replies in them are stored with your account. Following someone is not required before a conversation.\n\nContact numbers and visibility. A phone number on a listing is stored when you enter it. It is shown to people viewing that listing only if you agree to publish it. Your private contact settings are not the same thing as that published number. You can turn chat off for your account; a person who is blocked cannot message you.\n\nStorage and security. Account, listing, message, and file data are stored by the sign-in and database service configured for the app. Access to private rows is limited by account rules: guests can read public active listings, and private items such as messages require the signed-in participant. No method of storage is perfectly secure, and this policy does not promise that unauthorised access can never happen.\n\nNotifications and device permissions. The app can ask for permission to use the photo library, camera, microphone, and location when you add a listing, and for notifications when you allow alerts. In-app and push alerts can be turned on or off together in Notification settings. A separate switch for each category is not stored. A new follower, a new message, and support replies can create a notification when alerts are on.\n\nRetention and deletion. Information is kept while the account and the related listing or conversation exist. You can ask Technical support in the app to request account deletion. When a deletion request is recorded, it is scheduled for 14 days and can be cancelled while it is still pending. A completed deletion removes the account; some records, such as the deletion request itself, may remain as an operational record. Messages and listings may remain visible to the other person until they are deleted or hidden by the service.\n\nYour privacy rights. You can see and update the profile details the app lets you edit, turn notifications off, unpublish a contact number on a listing you control, unfollow someone, and ask support about the information held for your account. ALSOOR does not publish a separate regulator or a postal address in this app, so those requests are handled through Technical support.\n\nThird-party services. Sign-in, database storage, and file storage are provided by the service configured for the app. Maps directions open in the maps application you choose. Calls and WhatsApp open in those apps when you tap them, using a number the seller published. Those services have their own policies. ALSOOR does not sell your information as a product of this app.\n\nSupport and privacy inquiries. Use Technical support in the sidebar. Describe the request in the ticket. A reply appears in the same thread. Do not send passwords or full payment card numbers in a message.\n\nAccount deletion. The sidebar can delete the signed-in account after the password is confirmed again. Deleting the account removes the sign-in record and the profile. Personal listings, follows, favorites, notifications, blocks, and support tickets stored on that account are removed with the profile. A listing filed for a company moves to that company\'s owner. Messages already sent remain in the other person\'s conversation, and the sender reference is cleared. The buyer or seller reference on a conversation is cleared. An account that owns a company is not deleted while that company still exists. The administrator account is not deleted.';

  @override
  String get menuFavoritesEmptyTitle => 'No favorites yet';

  @override
  String get menuFavoritesEmptyMessage => 'Ads you save will appear here.';

  @override
  String get menuFavoriteUnavailable => 'This ad is no longer available.';

  @override
  String get menuMyAdsEmptyTitle => 'No ads yet';

  @override
  String get menuMyAdsEmptyMessage =>
      'Ads you publish will appear here, including drafts.';

  @override
  String get menuStatusDraft => 'Draft';

  @override
  String get menuStatusActive => 'Active';

  @override
  String get menuStatusReserved => 'Reserved';

  @override
  String get menuStatusSold => 'Sold';

  @override
  String get menuStatusExpired => 'Expired';

  @override
  String get menuStatusSuspended => 'Suspended';

  @override
  String get menuStatusRemoved => 'Removed';

  @override
  String get menuAuthFavorites => 'Sign in to see your favorites.';

  @override
  String get menuAuthMyAds => 'Sign in to see your ads.';

  @override
  String get menuAuthFollows => 'Sign in to see followers and following.';

  @override
  String get menuAuthNotifications => 'Sign in to see your notifications.';

  @override
  String get menuAuthNotificationSettings =>
      'Sign in to change notification settings.';

  @override
  String get menuAuthSupport => 'Sign in to contact support.';

  @override
  String get menuCouldNotLoad => 'Could not load';

  @override
  String get menuAccountNotConfigured =>
      'This account feature is unavailable because Supabase is not configured.';

  @override
  String get menuAccountNotSignedIn => 'Sign in to use this feature.';

  @override
  String get menuAccountInvalid => 'Check the details and try again.';

  @override
  String get menuAccountRateLimited => 'Too many requests. Try again later.';

  @override
  String get menuAccountClosed => 'This ticket is closed.';

  @override
  String get menuAccountNotFound => 'This could not be found.';

  @override
  String get menuAccountNetwork =>
      'Could not reach ALSOOR. Check your connection and try again.';

  @override
  String get menuAccountUnknown => 'Something went wrong. Try again.';

  @override
  String get addAdPhoneLabel => 'Mobile number';

  @override
  String get addAdPhoneHint => 'National number';

  @override
  String get addAdPhoneInvalid =>
      'Enter a valid mobile number for the selected country.';

  @override
  String get addAdPhoneConsent => 'I agree to publish this number on the ad.';

  @override
  String get addAdPhoneConsentError =>
      'Agree to publish the mobile number before posting.';

  @override
  String get addAdContactRequired =>
      'Add a valid mobile number and agree to publish it.';

  @override
  String get addAdDialKw => 'Kuwait (+965)';

  @override
  String get addAdDialSa => 'Saudi Arabia (+966)';

  @override
  String get addAdDialAe => 'United Arab Emirates (+971)';

  @override
  String get addAdDialQa => 'Qatar (+974)';

  @override
  String get addAdDialBh => 'Bahrain (+973)';

  @override
  String get addAdDialOm => 'Oman (+968)';

  @override
  String get listingSeller => 'Seller';

  @override
  String get listingSpecsTitle => 'Specifications';

  @override
  String get listingSpecsOverview => 'Overview';

  @override
  String get listingSpecsDetails => 'Details';

  @override
  String get listingViewSeller => 'View seller profile';

  @override
  String get listingCall => 'Call';

  @override
  String get listingWhatsApp => 'WhatsApp';

  @override
  String get listingShare => 'Share Listing';

  @override
  String get listingCopyLink => 'Copy Link';

  @override
  String get listingLinkCopied => 'Link copied';

  @override
  String get listingChat => 'Chat';

  @override
  String get listingChatUnavailable => 'This seller is not accepting chat.';

  @override
  String get listingChatFailed => 'Could not start the chat. Try again.';

  @override
  String get listingContactFailed => 'Could not open this contact method.';

  @override
  String get listingVideoLoading => 'Loading video…';

  @override
  String get listingVideoRetry => 'Try again';

  @override
  String get listingMute => 'Mute';

  @override
  String get listingUnmute => 'Unmute';

  @override
  String get listingFullscreen => 'Full screen';

  @override
  String get listingClose => 'Close';

  @override
  String get myAdsUpdatePhone => 'Update number';

  @override
  String get myAdsPhoneSaved => 'Contact number updated.';

  @override
  String get myAdsPhoneTitle => 'Contact number';

  @override
  String listingMediaCount(int current, int total) {
    return '$current/$total';
  }

  @override
  String get listingDirections => 'Directions';

  @override
  String get listingDirectionsFailed => 'Could not open Google Maps.';

  @override
  String get addAdCoreLocked =>
      'Category and country can only change before the ad is published.';

  @override
  String get myAdsSectionActive => 'Active';

  @override
  String get myAdsSectionExpired => 'Expired';

  @override
  String get myAdsSectionDrafts => 'Drafts';

  @override
  String get myAdsSectionOther => 'Other';

  @override
  String get myAdsEdit => 'Edit';

  @override
  String get myAdsDelete => 'Delete Advertisement';

  @override
  String get myAdsRepublish => 'Republish';

  @override
  String get myAdsPublish => 'Publish';

  @override
  String get myAdsDeleteTitle => 'Delete this advertisement?';

  @override
  String get myAdsDeleteBody =>
      'This removes the ad from ALSOOR. This cannot be undone.';

  @override
  String get myAdsDeleteConfirm => 'Delete';

  @override
  String get myAdsCancel => 'Cancel';

  @override
  String get myAdsRepublished => 'Your ad is published again.';

  @override
  String get myAdsDeleted => 'The ad was deleted.';

  @override
  String get myAdsSaved => 'Changes saved successfully';

  @override
  String get myAdsNotRenewable => 'This ad cannot be republished.';

  @override
  String get myAdsMediaInvalid => 'Check the photos and video, then try again.';

  @override
  String get myAdsCategoryLocked =>
      'Category and country stay as they were published. You can still change the city.';

  @override
  String get editAdTitle => 'Edit ad';

  @override
  String get editAdSave => 'Save';

  @override
  String get editAdSaving => 'Saving…';

  @override
  String get editAdPhotos => 'Photos';

  @override
  String get editAdAddPhoto => 'Add photo';

  @override
  String get editAdVideo => 'Video';

  @override
  String get editAdAddVideo => 'Add video';

  @override
  String get editAdRemove => 'Remove';

  @override
  String get editAdMoveBack => 'Move back';

  @override
  String get editAdMoveForward => 'Move forward';

  @override
  String get notifyGroupsTitle => 'Notification types';

  @override
  String get notifyGroupSubtitle => 'In-app alerts for this group.';

  @override
  String get notifyGroupMessages => 'Messages';

  @override
  String get notifyGroupReactions => 'Listing reactions';

  @override
  String get notifyGroupSupport => 'Support';

  @override
  String get notifyGroupFollows => 'Follows';

  @override
  String get notifyGroupListings => 'Listings';

  @override
  String get notifyGroupFindIt => 'Find It For Me';

  @override
  String get notifyGroupAccount => 'Account';

  @override
  String get pushNotConfigured =>
      'This build has no Firebase project, so push alerts cannot be delivered. In-app notifications still arrive. Push starts after Firebase is configured with FIREBASE_API_KEY, FIREBASE_APP_ID, FIREBASE_MESSAGING_SENDER_ID, and FIREBASE_PROJECT_ID.';

  @override
  String get browseCountryTitle => 'Choose your country';

  @override
  String get browseCountryMessage =>
      'Location is unavailable or outside the GCC. Choose a country to see its listings. You can change this in Settings.';

  @override
  String get browseCountryOutside =>
      'ALSOOR currently supports Kuwait, Saudi Arabia, the UAE, Qatar, Bahrain, and Oman. Choose a supported country to see its listings.';

  @override
  String get browseCountryPermission =>
      'Location permission is off or unavailable, so ALSOOR cannot detect your country. Choose a supported country to continue. You can allow location in Settings.';

  @override
  String get browseCountryOpenSettings => 'Open Settings';

  @override
  String get browseCountryLabel => 'Country';

  @override
  String get accountCountryMessage =>
      'Choose the GCC country for your account. You can change it later in Settings.';

  @override
  String get settingsSectionAccount => 'Account';

  @override
  String get settingsSectionNotifications => 'Notifications';

  @override
  String get settingsSectionPreferences => 'Preferences';

  @override
  String get settingsWhatsapp => 'WhatsApp';

  @override
  String get settingsContactUs => 'Contact us';

  @override
  String get settingsWhatsappFailed => 'WhatsApp could not be opened.';

  @override
  String get settingsTiktokFailed => 'TikTok could not be opened.';

  @override
  String get adminDashboard => 'Admin Dashboard';

  @override
  String get adminDenied => 'This account is not an administrator.';

  @override
  String get adminStats => 'Statistics';

  @override
  String get adminUsers => 'Users';

  @override
  String get adminListings => 'Listings';

  @override
  String get adminCategories => 'Categories';

  @override
  String get adminCompanies => 'Companies';

  @override
  String get adminDocuments => 'Company Documents';

  @override
  String get adminLicenses => 'Company Licenses';

  @override
  String get adminJobs => 'Jobs and applications';

  @override
  String get adminReports => 'Reports';

  @override
  String get adminAppeals => 'Appeals';

  @override
  String get adminCases => 'Activity Requiring Review';

  @override
  String get adminFraud => 'Suspicious activity';

  @override
  String get adminBanners => 'Advertising Slider';

  @override
  String get adminAnnouncements => 'General Notifications';

  @override
  String get adminAudienceAll => 'Everyone';

  @override
  String get adminSettings => 'Business rules';

  @override
  String get adminAudit => 'Review History';

  @override
  String get adminSearch => 'Search';

  @override
  String get adminSearchByUserNumber => 'Search by user number';

  @override
  String get adminUserNotFound => 'No matching user was found.';

  @override
  String get adminVerifyAccount => 'Verify account';

  @override
  String adminVerifyAccountConfirm(String name, int number) {
    return 'Verify $name, user number $number?';
  }

  @override
  String get adminAccountVerified => 'This account is verified.';

  @override
  String get adminUserListingsEmpty => 'This account has no listings.';

  @override
  String get adminAccountCreated => 'Account created';

  @override
  String get adminReason => 'Reason';

  @override
  String get adminSuspend => 'Suspend';

  @override
  String get adminReactivate => 'Reactivate';

  @override
  String get adminHide => 'Hide';

  @override
  String get adminRestore => 'Restore';

  @override
  String get adminRemove => 'Remove';

  @override
  String get adminApprove => 'Approve';

  @override
  String get adminReject => 'Reject';

  @override
  String get adminVerify => 'Verify';

  @override
  String get adminStaff => 'Staff';

  @override
  String get adminResolved => 'Resolved';

  @override
  String get adminInProgress => 'In progress';

  @override
  String get adminClosed => 'Closed';

  @override
  String get adminTitleEn => 'English title';

  @override
  String get adminTitleAr => 'Arabic title';

  @override
  String get adminBodyEn => 'English message';

  @override
  String get adminBodyAr => 'Arabic message';

  @override
  String get homeThemeToggle => 'Light or dark';

  @override
  String get smartMin => 'From';

  @override
  String get smartMax => 'Up to';

  @override
  String get smartYear => 'Year';

  @override
  String get saveSearch => 'Save search';

  @override
  String get searchSaved =>
      'Search saved. New matching listings appear in your notifications.';

  @override
  String get mapSearch => 'Map';

  @override
  String get mapAny => 'Any';

  @override
  String get mapKm => 'km';

  @override
  String get mapNearMe => 'Near me';

  @override
  String get mapEmpty => 'No listings with a public pin match these filters.';

  @override
  String get nearby => 'Nearby';

  @override
  String get nearbyDenied =>
      'Allow location access to filter listings by distance.';

  @override
  String get nearbyUnavailable => 'Location is unavailable on this device.';

  @override
  String get nearbyEmpty =>
      'No listings with a saved location are inside this distance.';

  @override
  String get nearbyAll => 'All categories';

  @override
  String get nearbySearch => 'Search titles or keywords';

  @override
  String get nearbyMyLocation => 'My Location';

  @override
  String get nearbyPlace => 'Long-press the map to choose where to search.';

  @override
  String get nearbyOpen => 'Open listing';

  @override
  String get videoFeed => 'Videos';

  @override
  String get videoEmpty => 'No listing videos yet.';

  @override
  String get videoDetails => 'Details';

  @override
  String get videoPlay => 'Play or pause';

  @override
  String get videoMute => 'Mute';

  @override
  String get priceHistory => 'Price history';

  @override
  String get priceReduced => 'Reduced';

  @override
  String get priceRaised => 'Raised';

  @override
  String get verifiedBadge => 'Verified';

  @override
  String get compareAdd => 'Compare';

  @override
  String get compareRemove => 'Remove from compare';

  @override
  String get compareOpen => 'Open comparison';

  @override
  String get compareFull => 'Compare up to 3 listings.';

  @override
  String get compareCategory => 'Choose listings from the same category.';

  @override
  String get compareTitle => 'Compare';

  @override
  String get compareEmpty => 'Add 2 or 3 listings from the same category.';

  @override
  String get comparePrice => 'Price';

  @override
  String get compareCity => 'Location';

  @override
  String get compareCondition => 'Condition';

  @override
  String get analyticsViews => 'Views';

  @override
  String get analyticsContacts => 'Contacts';

  @override
  String get analyticsFavorites => 'Favorites';

  @override
  String get analyticsShares => 'Shares';

  @override
  String get analyticsWeek => '7 days';

  @override
  String get analyticsMonth => '30 days';

  @override
  String get adminUnverify => 'Remove verification';

  @override
  String get adminVerifiedNow => 'Verified';

  @override
  String get adminVerificationDenied =>
      'Only an administrator can change verification.';

  @override
  String get adminVerificationIneligible =>
      'This account cannot be verified while it is inactive.';

  @override
  String get accountIndividual => 'Individual';

  @override
  String get accountCompany => 'Company';

  @override
  String get companySetupTitle => 'Company account';

  @override
  String get companyPending =>
      'An administrator reviews the company before it can publish.';

  @override
  String get companyTradeName => 'Trade name';

  @override
  String get companyDescription => 'Description';

  @override
  String get companyCountry => 'Country';

  @override
  String get companyCategory => 'Category';

  @override
  String get companyLicense => 'Commercial License Number';

  @override
  String get companyLicensePublicNotice =>
      'The commercial license number will be public on the company profile.';

  @override
  String get companyAuthority => 'Issuing authority';

  @override
  String get companyPhone => 'Phone';

  @override
  String get companyEmail => 'Contact email';

  @override
  String get companyNameRequired => 'Enter the company name.';

  @override
  String get companyLicenseRequired =>
      'Enter the license or registration number.';

  @override
  String get companyCountryRequired => 'Choose a country.';

  @override
  String get companyPhoneInvalid =>
      'Enter a phone number with the country code, such as +96550000000.';

  @override
  String get companyEmailInvalid => 'Enter a valid email address.';

  @override
  String get companyExpiry => 'License expiry';

  @override
  String get companyDocument => 'License photo';

  @override
  String get adminServices => 'Service prices';

  @override
  String get adminEnable => 'Enable';

  @override
  String get adminDisable => 'Disable';

  @override
  String get adminPrice => 'Price';

  @override
  String get serviceFree => 'Free during the current launch.';

  @override
  String servicePrice(String price, String currency) {
    return 'Price before payment: $price $currency. Payment is not collected in the app.';
  }

  @override
  String get onboardingSkip => 'Skip';

  @override
  String get onboardingBack => 'Back';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStart => 'Get Started';

  @override
  String get onboardingBrowseTitle => 'Browse every category';

  @override
  String get onboardingBrowseBody =>
      'Look through listings across vehicles, real estate, electronics, services, and every other category.';

  @override
  String get onboardingSearchTitle => 'Search and discover';

  @override
  String get onboardingSearchBody =>
      'Find products and services with a search that covers the whole marketplace.';

  @override
  String get onboardingPublishTitle => 'Publish a listing easily';

  @override
  String get onboardingPublishBody =>
      'Add the details, photos, and price, then publish your listing in a few steps.';

  @override
  String get onboardingContactTitle => 'Contact the seller';

  @override
  String get onboardingContactBody =>
      'Reach sellers through chat, WhatsApp, or a phone call.';

  @override
  String get recentlyViewed => 'Recently viewed';

  @override
  String get recentlyViewedEmpty => 'Listings you open will appear here.';

  @override
  String get recentlyViewedClear => 'Clear history';

  @override
  String get recentlyViewedRemove => 'Remove';

  @override
  String get instagram => 'Follow us on Instagram';

  @override
  String get tiktokFollow => 'Follow us on TikTok';

  @override
  String get advertisingSpace => 'Want to advertise here?';

  @override
  String get advertisingPlaceholder => 'Your banner can appear here.';

  @override
  String get advertisingContactLead => 'Want to advertise here? ';

  @override
  String get advertisingContactAction => 'Contact Administration';

  @override
  String get advertisingContactTail => '.';

  @override
  String get menuContactAdministration => 'Contact Administration';

  @override
  String get carouselAdvertisingTitle => 'Carousel Advertising';

  @override
  String get carouselAdvertisingAuth =>
      'Sign in to contact administration about carousel advertising.';

  @override
  String get carouselAdvertisingNew => 'New inquiry';

  @override
  String get carouselAdvertisingSubject => 'Carousel advertising';

  @override
  String get carouselAdvertisingEmptyTitle => 'No advertising inquiries';

  @override
  String get carouselAdvertisingEmptyMessage =>
      'Send a message and administration will reply in this conversation.';

  @override
  String get adminAdvertisingInquiries => 'Advertising Inquiries';

  @override
  String get supportCategoryAdvertising => 'Advertising';

  @override
  String get replayTutorial => 'Search Tutorial';

  @override
  String get tourFinish => 'Finish';

  @override
  String get tourBack => 'Back';

  @override
  String get tourNext => 'Next';

  @override
  String get tourSkip => 'Skip';

  @override
  String get tourFindSearchTitle => 'Search';

  @override
  String get tourFindSearchBody =>
      'Tap Search to find the listings you\'re looking for.';

  @override
  String get tourQueryTitle => 'Search';

  @override
  String get tourQueryBody =>
      'Enter a listing or product name to see matching results.';

  @override
  String get tourFiltersTitle => 'Filters';

  @override
  String get tourFiltersBody =>
      'Use filters to narrow results by price, category, and location.';

  @override
  String get tourOpenListingTitle => 'Listing';

  @override
  String get tourOpenListingBody =>
      'Tap a listing to view its photos, price, description, and seller information.';

  @override
  String get filterSearch => 'Filters';

  @override
  String get filterShowResults => 'Show Results';

  @override
  String get filterClear => 'Clear Filters';

  @override
  String get filterMinPrice => 'Min Price';

  @override
  String get filterMaxPrice => 'Max Price';

  @override
  String get filterPriceInvalid => 'Enter a valid price.';

  @override
  String get filterPriceNegative => 'Price cannot be negative.';

  @override
  String get filterPriceReversed => 'Minimum price cannot exceed the maximum.';

  @override
  String get filterCategory => 'Category';

  @override
  String get filterSubcategory => 'Subcategory';

  @override
  String get filterCity => 'City';

  @override
  String get filterArea => 'Area';

  @override
  String get filterAny => 'Any';

  @override
  String get filterCurrency => 'KWD';

  @override
  String get filterNoResults => 'No listings match these filters.';

  @override
  String get websiteQrSave => 'Save QR code';

  @override
  String get websiteQrShare => 'Share QR code';

  @override
  String get adminBannerTitle => 'Banner title';

  @override
  String get adminBannerLink => 'Destination link';

  @override
  String get adminBannerOrder => 'Order';

  @override
  String get adminBannerImage => 'Banner image';

  @override
  String get adminBannerSize =>
      'Use a 1200 × 400 px image (standard) or 2400 × 800 px (high-res). Keep a 3:1 aspect ratio. Other ratios are letterboxed with contain — they are never cropped or stretched.';

  @override
  String get adminBannerLinkHelp =>
      'Paste an http or https link, or a listing id.';

  @override
  String get bannerLinkFailed => 'This link could not be opened.';

  @override
  String get adminBannerAdd => 'Add banner';

  @override
  String get adminBannerEdit => 'Edit';

  @override
  String get adminBannerDelete => 'Delete banner';

  @override
  String get adminBannerActive => 'Active';

  @override
  String get sectionFeaturedListings => 'Featured Classified Listings';

  @override
  String get featuredEmptyTitle => 'No featured listings yet';

  @override
  String get featuredEmptyMessage =>
      'Featured listings appear here when they are available.';

  @override
  String get rateApp => 'Rate App';

  @override
  String vehicleStepProgress(int step) {
    return 'Step $step of 2';
  }

  @override
  String get vehicleStepContinue => 'Continue';

  @override
  String get vehicleStepBack => 'Back';

  @override
  String get platePrivacyTitle => 'License plate';

  @override
  String get platePrivacyHint =>
      'Drag the dark box over the plate, then choose whether the published photo keeps it visible.';

  @override
  String get platePrivacyShow => 'Show license plate';

  @override
  String get platePrivacyHide => 'Cover the plate with the ALSOOR mark';

  @override
  String get platePrivacyFailed =>
      'The plate could not be covered. Move the mark and try again. The original photo is not published.';

  @override
  String get platePrivacyWorking => 'Covering the plate…';

  @override
  String get platePrivacyReview =>
      'This is the photo that will be published. The plate is covered.';

  @override
  String get platePrivacyUse => 'Use this photo';

  @override
  String get platePrivacyPhotos =>
      'You can cover the license plate before a vehicle photo is published.';

  @override
  String get vehicleSectionAppearance => 'Appearance';

  @override
  String get vehicleSectionMechanical => 'Mechanical';

  @override
  String get vehicleSectionEquipment => 'Equipment';

  @override
  String get vehicleSectionSale => 'Sale details';

  @override
  String get vehicleCondition => 'Condition';

  @override
  String get vehicleConditionNew => 'New';

  @override
  String get vehicleConditionUsed => 'Used';

  @override
  String get vehicleConditionScrap => 'Scrap';

  @override
  String get vehicleInspection => 'Inspection report';

  @override
  String get vehicleInspectionHint =>
      'Optional PDF, JPG, PNG, or WEBP, up to 10 MB.';

  @override
  String get vehicleInspectionReady => 'Inspection report attached';

  @override
  String get vehicleInspectionRemove => 'Remove report';

  @override
  String get vehicleOpenInspection => 'Open inspection report';

  @override
  String get vehicleFilterTitle => 'Vehicle';

  @override
  String get filterBrand => 'Brand';

  @override
  String get filterModel => 'Model';

  @override
  String get filterYearFrom => 'Year from';

  @override
  String get filterYearTo => 'Year to';

  @override
  String get filterOrigin => 'Origin';

  @override
  String get filterMileageFrom => 'Mileage from (km)';

  @override
  String get filterMileageTo => 'Mileage to (km)';

  @override
  String get filterCondition => 'Condition';

  @override
  String get filterAll => 'All';

  @override
  String get filters => 'Filters';

  @override
  String get filterListings => 'Filter Listings';

  @override
  String get applyFilters => 'Apply Filters';

  @override
  String get filterReset => 'Reset';

  @override
  String searchMatchCount(int count) {
    return '$count ads';
  }

  @override
  String get noticeToday => 'Today';

  @override
  String get noticeYesterday => 'Yesterday';

  @override
  String get noticeOlder => 'Older';

  @override
  String get addAdPreview => 'Preview';

  @override
  String get closeFilters => 'Close';

  @override
  String get filterTransmission => 'Transmission';

  @override
  String get filterFuel => 'Fuel';

  @override
  String get filterInspection => 'Inspection';

  @override
  String get filterPayment => 'Payment';

  @override
  String get vehicleHubNewCars => 'New Cars';

  @override
  String get vehicleHubUsedCars => 'Used Cars';

  @override
  String get vehicleHubScrapCars => 'Scrap Cars';

  @override
  String get vehicleHubMotorcycles => 'Motorcycles';

  @override
  String get vehicleHubBoats => 'Boats and Jet Skis';

  @override
  String get vehicleHubParts => 'Vehicle Spare Parts';

  @override
  String get vehicleHubTrucks => 'Trucks and Equipment';

  @override
  String get vehicleHubNewBadge => 'New';

  @override
  String get vehicleOriginHeading => 'Browse by Manufacturer Origin';

  @override
  String get vehicleOriginUsa => 'USA';

  @override
  String get vehicleOriginChina => 'China';

  @override
  String get vehicleOriginJapan => 'Japan';

  @override
  String get vehicleOriginGermany => 'Germany';

  @override
  String get vehicleOriginEurope => 'Europe';

  @override
  String get vehicleOriginSouthKorea => 'South Korea';

  @override
  String get vehicleOriginEmptyTitle => 'No matching cars';

  @override
  String get vehicleOriginEmptyMessage =>
      'No cars from this manufacturer origin are listed in the selected country.';

  @override
  String get vehicleManufacturerOrigin => 'Brand Country of Origin';

  @override
  String get vehicleOriginDetected => 'Detected from the selected brand';

  @override
  String get vehicleOriginUnknown =>
      'This brand has no verified country of origin';

  @override
  String get categorySensitiveServiceNotice =>
      'This is an advertisement. ALSOOR does not confirm a license, permit, or official status.';

  @override
  String get categoryAccountSafetyNotice =>
      'Do not include a password, login code, or recovery code.';

  @override
  String get addAdOriginMismatch =>
      'This country does not match the selected brand.';

  @override
  String get adminCategoryImages => 'Category images';

  @override
  String get adminCategoryImageChoose => 'Choose image';

  @override
  String get adminCategoryImageSave => 'Save image';

  @override
  String get adminCategoryImageRestore => 'Restore default image';

  @override
  String get adminCategoryImageSaved => 'Image saved';

  @override
  String get adminCategoryImageInvalid =>
      'Use a JPG, PNG, or WEBP image up to 5 MB.';

  @override
  String get adminCategoryImageEmpty => 'No categories match your search.';

  @override
  String get adminCategoryImageCurrent => 'Current image';

  @override
  String get categoryAnimalClaimNotice =>
      'This is the seller\'s description. ALSOOR does not confirm health, vaccination, or pedigree.';

  @override
  String get categoryAuthenticityNotice =>
      'Authenticity details are supplied by the seller. ALSOOR does not verify them.';

  @override
  String get categoryJobPreferenceNotice =>
      'Nationality and gender preferences are optional and must follow the law that applies to this job.';

  @override
  String get jobVacancyTitle => 'Job title';

  @override
  String get jobSeekerTitle => 'Desired job title';

  @override
  String get jobApplicationsClosed => 'Applications Closed';

  @override
  String get jobApplicationsOpen => 'Open';

  @override
  String get jobApplicationStatus => 'Application status';

  @override
  String get jobFilterAny => 'Any';

  @override
  String get jobSalaryFrom => 'Salary from';

  @override
  String get jobSalaryTo => 'Salary to';

  @override
  String get jobExperienceFilter => 'Minimum years';

  @override
  String get browsePriceFrom => 'Min Price';

  @override
  String get browsePriceTo => 'Max Price';

  @override
  String get browseResetFilters => 'Reset filters';

  @override
  String get browseListView => 'List';

  @override
  String get browseGridView => 'Grid';

  @override
  String get browseSliderView => 'Slider';

  @override
  String get browseNoMatches => 'No matching listings';

  @override
  String get browseNoMatchesMessage =>
      'No listings match these filters in the selected country.';

  @override
  String get browseInvalidRange => 'The minimum is higher than the maximum.';

  @override
  String get discardAttributesTitle => 'Change category?';

  @override
  String get discardAttributesBody =>
      'Fields that do not belong to the new category will be removed. Saved fields that still apply are kept.';

  @override
  String get discardAttributesConfirm => 'Remove those fields';

  @override
  String get browseCancel => 'Cancel';

  @override
  String get continueBrowsing => 'Continue';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortNewest => 'Newest';

  @override
  String get sortOldest => 'Oldest';

  @override
  String get sortPriceLow => 'Price: low to high';

  @override
  String get sortPriceHigh => 'Price: high to low';

  @override
  String get sortYear => 'Year: newest';

  @override
  String get sortYearOldest => 'Year: oldest';

  @override
  String get sortMileage => 'Mileage: lowest';

  @override
  String get sortMileageHigh => 'Mileage: highest';

  @override
  String get soldConfirmTitle => 'Confirm the sale';

  @override
  String get soldConfirmBody =>
      'Are you sure you want to mark this listing as sold?';

  @override
  String get soldConfirmAction => 'Confirm';

  @override
  String get soldSuccess => 'The listing is marked as sold.';

  @override
  String get markAvailable => 'Mark as available again';

  @override
  String get markAvailableSuccess => 'The listing is available again.';

  @override
  String get pinPromptTitle =>
      'Want to pin your listing? Contact administration.';

  @override
  String get pinPromptBody =>
      'Contacting administration does not pin the listing.';

  @override
  String get pinPromptContact => 'Contact administration';

  @override
  String get pinPromptDismiss => 'Not now';

  @override
  String get removeProfilePhoto => 'Remove profile picture';

  @override
  String get removeProfilePhotoBody =>
      'Your profile will show the default picture. This does not delete shared files.';

  @override
  String get requestVerification => 'Verify Your Account';

  @override
  String get accountVerificationTitle => 'Account verification';

  @override
  String get accountVerificationAuth =>
      'Sign in to ask ALSOOR to verify your account.';

  @override
  String get accountVerificationExplanation =>
      'This request goes to ALSOOR administration. Your account stays unverified until an administrator approves it.';

  @override
  String get accountVerificationSubject => 'I would like to verify my account';

  @override
  String get accountVerificationMessageLabel => 'Additional message (optional)';

  @override
  String get accountVerificationSent =>
      'Your verification request was sent to administration.';

  @override
  String get accountVerificationAlready => 'This account is already verified.';

  @override
  String get verificationExplanation =>
      'Administration has verified this account under its verification process.';

  @override
  String get browseCountryHint =>
      'Choose the country whose listings you want to see';

  @override
  String get adminPin => 'Pin';

  @override
  String get adminUnpin => 'Unpin';

  @override
  String get adminShow => 'Show';

  @override
  String get adminDelete => 'Delete';

  @override
  String get adminHomepageCopy => 'Homepage text';

  @override
  String get adminHomepageCopyHelp =>
      'This is the buy-and-sell headline on the home screen. Arabic and English are saved separately.';

  @override
  String get adminHomepageCopyEn => 'English headline';

  @override
  String get adminHomepageCopyAr => 'Arabic headline';

  @override
  String get adminHomepageCopyInvalid =>
      'Enter both headlines, with no more than 120 characters each.';

  @override
  String get adminHomepageCopySaved => 'Homepage text saved.';

  @override
  String get adminHomepageSloganSaveFailed =>
      'The homepage slogan could not be saved. The previous setting is restored.';

  @override
  String get adminRestoreTitle => 'Restore this advertisement?';

  @override
  String get adminRestoreBody => 'The advertisement becomes visible again.';

  @override
  String get adminListingDeleted => 'Advertisement deleted.';

  @override
  String get adminListingRestored => 'Advertisement restored.';

  @override
  String get adminListingHidden => 'Advertisement hidden.';

  @override
  String get adminListingShown => 'Advertisement shown.';

  @override
  String get adminListingPinned => 'Advertisement pinned.';

  @override
  String get adminListingUnpinned => 'Advertisement unpinned.';

  @override
  String get pinnedListing => 'Pinned';

  @override
  String get verificationConsentTitle => 'Verification conditions';

  @override
  String get verificationConditionEmail =>
      'The account must have a confirmed email address.';

  @override
  String get verificationConditionPhone =>
      'A mobile phone number is not required for verification.';

  @override
  String get verificationConditionOwner =>
      'You must be the legitimate owner of this account.';

  @override
  String get verificationConditionDocument =>
      'You must provide a valid government-issued identity document.';

  @override
  String get verificationConditionSelfie =>
      'You must submit a clear selfie that shows your face.';

  @override
  String get verificationConditionMatch =>
      'The identity document must belong to you.';

  @override
  String get verificationConditionAccount =>
      'The account must not be suspended or involved in confirmed fraud or impersonation.';

  @override
  String get verificationConditionFalse =>
      'False or manipulated documents may lead to rejection or revocation.';

  @override
  String get verificationConditionMeaning =>
      'Verification means the account identity was reviewed. It does not guarantee listings, products, payments, or transactions.';

  @override
  String get verificationConditionMore =>
      'Administration may ask for more information or reject the request when verification cannot be completed.';

  @override
  String get verificationConditionRevoke =>
      'Verification may be revoked if the account later violates these conditions.';

  @override
  String get verificationPrivacyTitle => 'Privacy';

  @override
  String get verificationPrivacyBody =>
      'ALSOOR collects the identity document photo, the selfie, your account identifier, your confirmed email address, the time you consent, and the administrator\'s decision. They are collected so an administrator can compare the photographs and decide whether to verify the account. Only you and authorized ALSOOR administrators can open the photographs. They are not shown on your public profile, in listing feeds, or in analytics. After a request is rejected, the photographs are kept for 30 days from that rejection decision and are then deleted from private storage. If verification is later revoked, the photographs are kept for 30 days from the revocation and are then deleted. Photographs for an account that is still verified are kept until ALSOOR approves a separate retention period. Pending requests, and requests that ask for new photographs, are not deleted automatically. The verification decision and its audit history are kept after the photographs are deleted.';

  @override
  String get verificationConsentOff => 'Not Agreed';

  @override
  String get verificationConsentOn => 'I Agree to the Terms';

  @override
  String get verificationAgree => 'Agree & Continue';

  @override
  String get verificationEmailRequired =>
      'Confirm your email address before submitting a verification request.';

  @override
  String get verificationUploadTitle => 'Identity documents';

  @override
  String get verificationIdentityLabel => 'Identity document photo';

  @override
  String get verificationSelfieLabel => 'Selfie photo';

  @override
  String get verificationReplace => 'Replace';

  @override
  String get verificationChoosePhoto => 'Choose a photo';

  @override
  String get verificationFileType => 'Use a JPEG, PNG, or WebP photo.';

  @override
  String get verificationFileSize => 'Each photo must be 8 MB or smaller.';

  @override
  String get verificationUploadFailed =>
      'The upload did not finish. Check the photos and try again.';

  @override
  String get verificationSubmit => 'Submit Verification Request';

  @override
  String get verificationStatusReview => 'Under Review';

  @override
  String get verificationStatusVerified => 'Verified';

  @override
  String get verificationStatusRejected => 'Rejected';

  @override
  String get verificationStatusResubmit => 'Resubmission Required';

  @override
  String get verificationStatusRevoked =>
      'Verification was removed. You can submit a new request.';

  @override
  String get verificationStatusExpired =>
      'Verification expired. An administrator must approve the renewal.';

  @override
  String get verificationValidUntil => 'Valid until';

  @override
  String get verificationLicenseLabel => 'Commercial license document';

  @override
  String get verificationLicenseMissing =>
      'Register the company license number before requesting verification.';

  @override
  String get verificationLicenseMismatch =>
      'The license number does not match the registered commercial license.';

  @override
  String get verificationChooseFile => 'Choose a file';

  @override
  String get verificationRetry => 'Try again';

  @override
  String get verificationArchive => 'Archive';

  @override
  String get verificationArchiveTitle => 'Archive this request?';

  @override
  String get verificationArchiveBody =>
      'The request leaves the active queue. Current verification stays unchanged, and the decision remains in Review History.';

  @override
  String get verificationArchiveConfirm => 'Archive request';

  @override
  String get reviewHistoryEmpty => 'No review history yet.';

  @override
  String get reviewHistoryUnavailable => 'Review history is unavailable.';

  @override
  String get reviewHistorySearch => 'Search by name or account';

  @override
  String get reviewHistoryAllDecisions => 'All decisions';

  @override
  String get reviewHistoryRenewed => 'Renewed';

  @override
  String get reviewHistoryRevoked => 'Revoked';

  @override
  String get reviewHistoryExpired => 'Expired';

  @override
  String get reviewHistoryArchived => 'Archived';

  @override
  String get reviewHistorySubmitted => 'Submitted';

  @override
  String get reviewHistoryActor => 'Administrator';

  @override
  String get reviewHistoryRequest => 'Request';

  @override
  String get reviewHistoryWhen => 'Decision time';

  @override
  String get reviewHistoryAccount => 'Account';

  @override
  String get verificationDuplicate =>
      'A verification request is already under review.';

  @override
  String get verificationResubmit => 'Submit again';

  @override
  String get adminVerificationRequests => 'Verification Requests';

  @override
  String get verificationAdminEmpty => 'No verification requests yet.';

  @override
  String get verificationAdminApprove => 'Approve';

  @override
  String get verificationAdminReject => 'Reject';

  @override
  String get verificationAdminResubmit => 'Request resubmission';

  @override
  String get verificationAdminHistory => 'Previous decisions';

  @override
  String get verificationSubmittedOn => 'Submitted';

  @override
  String get adminStories => 'Official stories';

  @override
  String get storyRingLabel => 'ALSOOR';

  @override
  String get storyPublish => 'Publish story';

  @override
  String get storyTextHint => 'Write a story';

  @override
  String get storyPhoto => 'Photo';

  @override
  String get storyVideo => 'Video';

  @override
  String get storyDelete => 'Delete story';

  @override
  String get storyViewers => 'Viewers';

  @override
  String get storyExpired => 'This story is no longer available';

  @override
  String get storyLike => 'Like';

  @override
  String get storyUnlike => 'Unlike';

  @override
  String get storyFollow => 'Follow';

  @override
  String get storyFollowing => 'Following';

  @override
  String get storyEmpty => 'No active stories';

  @override
  String get storySaved => 'Story published';

  @override
  String get storyFailed => 'The story could not be published';

  @override
  String get storyTooLarge => 'This file is too large';

  @override
  String get storyTooLong => 'Sorry, the maximum video length is one minute.';

  @override
  String get storyUnavailable =>
      'The official account is not ready for stories yet';

  @override
  String get storyMediaFailed => 'This story could not be loaded';

  @override
  String get storyRetry => 'Try again';

  @override
  String get storyUnsupported => 'This file cannot be played on this device';

  @override
  String get userIdLabel => 'User ID';

  @override
  String get profilePhoneLabel => 'Phone number';

  @override
  String get previewBackToEdit => 'Back to editing';

  @override
  String get previewCurrency => 'Currency';

  @override
  String get previewVideoReady => 'Selected';

  @override
  String get previewPlateApplied => 'Applied to the photo';

  @override
  String get userIdCopied => 'User ID copied';

  @override
  String get officialAdministration => 'Administration';

  @override
  String get adminTotalUsers => 'Total Users';

  @override
  String get adminUsersEmpty => 'No users match these filters.';

  @override
  String get adminUsersFailed => 'Users could not be loaded.';

  @override
  String get adminFilterAll => 'All';

  @override
  String get adminFilterType => 'Account type';

  @override
  String get adminFilterVerification => 'Verification';

  @override
  String get adminFilterStatus => 'Status';

  @override
  String get adminStatusActive => 'Active';

  @override
  String get adminStatusSuspended => 'Suspended';

  @override
  String get adminStatusBanned => 'Banned';

  @override
  String get adminVerifiedFilter => 'Verified';

  @override
  String get adminUnverifiedFilter => 'Unverified';

  @override
  String get adminActions => 'Actions';

  @override
  String get adminConfirmVerify => 'Verify this account?';

  @override
  String get adminConfirmRevoke => 'Revoke verification for this account?';

  @override
  String get adminLoadMore => 'Load more';

  @override
  String get statsToday => 'Today';

  @override
  String get statsLast7Days => 'Last 7 days';

  @override
  String get statsLast30Days => 'Last 30 days';

  @override
  String get statsCustomRange => 'Custom range';

  @override
  String get statsUnavailable => 'Unavailable';

  @override
  String get statsLifetime => 'Lifetime';

  @override
  String get statsNewToday => 'New today';

  @override
  String get statsNewWeek => 'New this week';

  @override
  String get statsNewMonth => 'New this month';

  @override
  String get statsNewInPeriod => 'New in selected period';

  @override
  String get statsVerification => 'Verification';

  @override
  String get statsPending => 'Pending';

  @override
  String get statsApproved => 'Approved';

  @override
  String get statsRejected => 'Rejected';

  @override
  String get statsExpiredVerification => 'Expired verification';

  @override
  String get statsVerifiedIndividuals => 'Verified individuals';

  @override
  String get statsVerifiedCompanies => 'Verified companies';

  @override
  String get statsActive => 'Active';

  @override
  String get statsSold => 'Sold';

  @override
  String get statsExpired => 'Expired';

  @override
  String get statsRemoved => 'Removed listings';

  @override
  String get statsPinned => 'Pinned';

  @override
  String get statsByCountry => 'By country';

  @override
  String get statsByCategory => 'By primary category';

  @override
  String get statsModeration => 'Moderation and support';

  @override
  String get statsReportsOpen => 'Open reports';

  @override
  String get statsReportsReview => 'Reports in review';

  @override
  String get statsReportsResolved => 'Resolved reports';

  @override
  String get statsReportsDismissed => 'Dismissed reports';

  @override
  String get statsPendingAppeals => 'Pending appeals';

  @override
  String get statsConversations => 'Conversations';

  @override
  String get statsSupport => 'Support inquiries';

  @override
  String get statsScheduled => 'Scheduled';

  @override
  String get statsStories => 'Stories';

  @override
  String get statsActiveStories => 'Active stories';

  @override
  String get statsExpiredStories => 'Expired stories';

  @override
  String get statsFailed => 'Statistics could not be loaded.';

  @override
  String get statsTotalUsers => 'Total Users';

  @override
  String get statsVerifiedUsers => 'Verified Users';

  @override
  String get statsUnverifiedUsers => 'Unverified Users';

  @override
  String get statsVerificationRequests => 'Total Verification Requests';

  @override
  String get statsTotalListings => 'Total Listings';

  @override
  String get statsActiveListings => 'Active Listings';

  @override
  String get statsTotalBanners => 'Total Slider Banners';

  @override
  String get statsActiveBanners => 'Active Slider Banners';

  @override
  String get statsSectionEmpty =>
      'No statistics have been selected for this section yet.';

  @override
  String get statsMetricUnavailable => 'Unavailable';

  @override
  String get pinNotice => 'Want to pin your listing? Contact live support.';

  @override
  String get pinInquirySubject => 'طلب تثبيت الإعلان';

  @override
  String get appealTitle => 'Appeal';

  @override
  String get appealExplanation =>
      'Explain why this decision should be reviewed.';

  @override
  String get appealSubmit => 'Submit appeal';

  @override
  String get appealPending => 'Pending';

  @override
  String get appealAccepted => 'Accepted';

  @override
  String get appealRejected => 'Rejected';

  @override
  String get appealWithdrawn => 'Withdrawn';

  @override
  String get appealDuplicate =>
      'A pending appeal already exists for this decision.';

  @override
  String get appealUnavailable => 'This decision cannot be appealed.';

  @override
  String get appealEmpty => 'There is no moderation decision you can appeal.';

  @override
  String get appealSent => 'Your appeal was submitted.';

  @override
  String get adminQueueEmpty => 'Nothing is waiting in this queue.';

  @override
  String get adminConfirmTitle => 'Confirm';

  @override
  String get adminConfirmBody =>
      'This decision is recorded and cannot be undone from this screen.';

  @override
  String get adminAllStatuses => 'All statuses';

  @override
  String get adminCountsFailed => 'Pending counts could not be loaded.';

  @override
  String get verificationReceived =>
      'Your account verification request was received.\n\nThe submitted information will be reviewed, and the review can take up to 24 hours.\n\nYou will be notified as soon as the review is finished, whether it is approved or declined.\n\nThank you for your trust.';

  @override
  String get verificationCameraUnavailable =>
      'The front camera could not be opened. Allow camera access and try again.';

  @override
  String get listingOnBid => 'On bid';

  @override
  String get listingCurrentOffer => 'Current highest offer';

  @override
  String get listingCurrentOfferField => 'Current highest offer';

  @override
  String get listingPriceNormal => 'Normal price';

  @override
  String get addAdVideoRecordLimit =>
      'The maximum recording length is 30 seconds. Recording stops at 30 seconds.';

  @override
  String get watermarkSize => 'Watermark size';

  @override
  String get watermarkSizeSmall => 'Small';

  @override
  String get watermarkSizeMedium => 'Medium';

  @override
  String get watermarkSizeLarge => 'Large';

  @override
  String get plateOriginalShow => 'Show license plate';

  @override
  String get plateOriginalMissing =>
      'The original photo was not stored, so the covered plate cannot be restored.';

  @override
  String get findItTitle => 'Find It For Me';

  @override
  String get findItSubtitle =>
      'Tell sellers what you are looking for. People with a live ad in that category can send an offer.';

  @override
  String get findItMyRequests => 'My requests';

  @override
  String get findItMatching => 'Matching requests';

  @override
  String get findItCreate => 'New request';

  @override
  String get findItEmptyMineTitle => 'No requests yet';

  @override
  String get findItEmptyMineMessage =>
      'Post what you want and sellers with a matching ad can offer it.';

  @override
  String get findItEmptyMatchingTitle => 'No matching requests';

  @override
  String get findItEmptyMatchingMessage =>
      'Requests appear here when you have a live ad in the same category.';

  @override
  String get findItLoadFailed => 'Could not load requests.';

  @override
  String get findItRetry => 'Try again';

  @override
  String get findItLoadMore => 'Load more';

  @override
  String get findItStatusAll => 'All';

  @override
  String get findItStatusOpen => 'Open';

  @override
  String get findItStatusClosed => 'Closed';

  @override
  String get findItStatusExpired => 'Expired';

  @override
  String get findItStatusPending => 'Pending';

  @override
  String get findItStatusAccepted => 'Accepted';

  @override
  String get findItStatusRejected => 'Declined';

  @override
  String get findItStatusWithdrawn => 'Withdrawn';

  @override
  String get findItBudgetOptional => 'Max budget (KWD)';

  @override
  String get findItNoBudget => 'No budget set';

  @override
  String get findItKwd => 'KWD';

  @override
  String findItBudgetAmount(String amount) {
    return '$amount KWD';
  }

  @override
  String get findItCondition => 'Condition';

  @override
  String get findItConditionAny => 'Any condition';

  @override
  String get findItConditionNew => 'New';

  @override
  String get findItConditionLikeNew => 'Like new';

  @override
  String get findItConditionUsed => 'Used';

  @override
  String get findItConditionRefurbished => 'Refurbished';

  @override
  String get findItConditionForParts => 'For parts';

  @override
  String get findItConditionScrap => 'Scrap';

  @override
  String get findItExpires => 'Expiration date';

  @override
  String get findItExpiresRequired => 'Choose a future expiration date.';

  @override
  String findItExpiresOn(String date) {
    return 'Expires $date';
  }

  @override
  String findItClosedOn(String date) {
    return 'Closed $date';
  }

  @override
  String get findItTitleField => 'Title';

  @override
  String get findItTitleHint => 'What are you looking for?';

  @override
  String get findItTitleInvalid => 'Use 3 to 120 characters.';

  @override
  String get findItDescription => 'Description';

  @override
  String get findItDescriptionHint =>
      'Brand, model, area, or anything that helps a seller.';

  @override
  String get findItDescriptionInvalid =>
      'Add a description up to 5000 characters.';

  @override
  String get findItCategory => 'Category';

  @override
  String get findItCategoryRequired => 'Choose a category.';

  @override
  String get findItSelectCategory => 'Select a category';

  @override
  String get findItSubcategory => 'Subcategory';

  @override
  String get findItSubcategoryAny => 'Any subcategory';

  @override
  String get findItImages => 'Reference images';

  @override
  String get findItAddPhotos => 'Add photos';

  @override
  String get findItTakePhoto => 'Take photo';

  @override
  String get findItRemoveImage => 'Remove';

  @override
  String get findItImageLimit => 'You can add up to 10 images.';

  @override
  String get findItSubmit => 'Publish request';

  @override
  String get findItSave => 'Save changes';

  @override
  String get findItEdit => 'Edit';

  @override
  String get findItClose => 'Close request';

  @override
  String get findItCloseTitle => 'Close this request?';

  @override
  String get findItCloseBody =>
      'Sellers will no longer be able to send offers.';

  @override
  String get findItCloseConfirm => 'Close';

  @override
  String get findItCancel => 'Cancel';

  @override
  String get findItCreated => 'Your request was published.';

  @override
  String get findItUpdated => 'Your request was updated.';

  @override
  String get findItClosedDone => 'The request was closed.';

  @override
  String get findItOffers => 'Offers';

  @override
  String get findItOffersEmpty => 'No offers yet.';

  @override
  String get findItOfferPrice => 'Price (KWD)';

  @override
  String get findItOfferTitle => 'Offer title';

  @override
  String get findItOfferDescription => 'Description';

  @override
  String get findItOfferMessage => 'Message to the buyer';

  @override
  String get findItOfferListing => 'Attach one of your ads';

  @override
  String get findItOfferListingNone => 'No ad attached';

  @override
  String get findItOfferSubmit => 'Send offer';

  @override
  String get findItOfferSent => 'Your offer was sent.';

  @override
  String get findItMakeOffer => 'Make an offer';

  @override
  String get findItAccept => 'Accept';

  @override
  String get findItReject => 'Decline';

  @override
  String get findItWithdraw => 'Withdraw';

  @override
  String get findItAcceptTitle => 'Accept this offer?';

  @override
  String get findItRejectTitle => 'Decline this offer?';

  @override
  String get findItWithdrawTitle => 'Withdraw this offer?';

  @override
  String get findItOfferAccepted => 'The offer was accepted.';

  @override
  String get findItOfferRejected => 'The offer was declined.';

  @override
  String get findItOfferWithdrawn => 'The offer was withdrawn.';

  @override
  String get findItContactSeller => 'Contact seller';

  @override
  String get findItContactBuyer => 'Contact buyer';

  @override
  String get findItCompare => 'Compare offers';

  @override
  String get findItCompareEmpty => 'Add at least two offers to compare them.';

  @override
  String get findItCompareTitle => 'Compare offers';

  @override
  String findItRequestNumber(String number) {
    return 'Request #$number';
  }

  @override
  String get findItSeller => 'Seller';

  @override
  String get findItUnavailable =>
      'Find It For Me is not available in this build.';

  @override
  String get findItSignInRequired => 'Sign in to use Find It For Me.';

  @override
  String get findItAuthMessage =>
      'Sign in to post a request or answer one that matches your ads.';

  @override
  String get findItInvalidRequest => 'Check the request and try again.';

  @override
  String get findItInvalidBudget =>
      'Enter a budget from 0.000 to 999999999.999 KWD.';

  @override
  String get findItInvalidPrice =>
      'Enter a price from 0.000 to 999999999.999 KWD.';

  @override
  String get findItInvalidExpires => 'Choose an expiration time in the future.';

  @override
  String get findItInvalidCategory => 'That category cannot be used.';

  @override
  String get findItInvalidListing => 'That ad cannot be attached.';

  @override
  String get findItRequestClosed => 'This request is closed.';

  @override
  String get findItRequestExpired => 'This request has expired.';

  @override
  String get findItNotFound => 'This request could not be found.';

  @override
  String get findItNotEligible =>
      'You need a live ad in this category before you can offer.';

  @override
  String get findItOwnRequest => 'You cannot offer on your own request.';

  @override
  String get findItOfferPending =>
      'You already have a pending offer on this request.';

  @override
  String get findItOfferTitleInvalid =>
      'Use 3 to 120 characters, or attach an ad.';

  @override
  String get findItPriceRequired => 'Enter a price in KWD.';

  @override
  String get findItImageRejected => 'One of the images could not be saved.';

  @override
  String get findItRateLimited => 'Too many attempts. Try again later.';

  @override
  String get findItBlocked => 'Messaging is blocked between these accounts.';

  @override
  String get findItNetwork => 'Check your connection and try again.';

  @override
  String get findItUnknown => 'Something went wrong. Try again.';

  @override
  String get findItRestricted => 'Your account cannot post or offer right now.';

  @override
  String get findItServerMissing =>
      'Find It For Me is not available on the server yet.';

  @override
  String get categoryDigitalStores => 'Digital Stores';

  @override
  String get storeDirectoryEmpty => 'No published stores yet.';

  @override
  String get storeSearch => 'Search this store';

  @override
  String get storeClosed => 'Closed';

  @override
  String get storeOpen => 'Open';

  @override
  String get storeContact => 'Contact the store';

  @override
  String get storeFeatured => 'Featured';

  @override
  String get storeNewArrivals => 'New arrivals';

  @override
  String get storeCurrentOffers => 'Current offers';

  @override
  String get storeAll => 'All';

  @override
  String get storeUnavailable => 'Unavailable';

  @override
  String get storeRequest => 'Send a purchase request';

  @override
  String get storeRequestSent =>
      'Request sent. ALSOOR did not collect payment.';

  @override
  String get storePaymentNotice =>
      'This is a purchase request. ALSOOR does not collect payment.';

  @override
  String get storePending => 'Pending';

  @override
  String get storeConfirmed => 'Confirmed';

  @override
  String get storeCancelled => 'Cancelled';

  @override
  String get storeCompleted => 'Completed';

  @override
  String get storeDashboard => 'Store dashboard';

  @override
  String get storeTypeLabel => 'Store type';

  @override
  String get storeTypeInternal => 'In-app store';

  @override
  String get storeTypeExternal => 'External website store';

  @override
  String get storeWebsiteUrl => 'Store website URL';

  @override
  String get storeWebsiteInvalid => 'Enter a public HTTPS website address.';

  @override
  String get storeLogoInvalid => 'Choose a JPEG, PNG, or WebP logo under 8 MB.';

  @override
  String get storeNameInvalid =>
      'Enter a store name between 2 and 80 characters.';

  @override
  String get storePublished => 'Published';

  @override
  String get storeHidden => 'Hidden';

  @override
  String get storeStatusLabel => 'Status';

  @override
  String get storeDisplayOrder => 'Display order';

  @override
  String get storeLogoRequired => 'A store logo is required.';

  @override
  String get storeRetry => 'Try again';

  @override
  String get storeRemoveDirectory => 'Remove from directory';

  @override
  String get storeDeletePermanent => 'Delete store';

  @override
  String get storeDeletePermanentTitle => 'Delete this store permanently';

  @override
  String get storeDeletePermanentBody =>
      'Delete this store permanently? This cannot be undone.';

  @override
  String get storeDeletePermanentConfirm => 'Delete permanently';

  @override
  String get storeLogoCropTitle => 'Crop the logo';

  @override
  String get storeLogoUseOriginal => 'Use the photo';

  @override
  String get storeLogoCrop => 'Crop photo';

  @override
  String get storeWebsiteMissing =>
      'This store does not have a website address yet.';

  @override
  String get storeVisitWebsite => 'Visit website';

  @override
  String get storeExternalNote =>
      'This store opens on the merchant\'s website.';

  @override
  String get storeCompletedNotRevenue =>
      'Completed requests are not collected revenue.';

  @override
  String get storeWebsiteVisitsNotTracked =>
      'Visits to the merchant\'s website are not measured here.';

  @override
  String get storeOwnershipRetry =>
      'Couldn\'t check store ownership. Try again.';

  @override
  String get storeSlug => 'Store link';

  @override
  String get storeNoStore =>
      'An administrator creates your store. Branding and products are ready as soon as it is assigned.';

  @override
  String get storeInventory => 'Inventory';

  @override
  String get storeOrders => 'Requests';

  @override
  String get storePromotions => 'Offers';

  @override
  String get storeAnalytics => 'Activity';

  @override
  String get storeBranding => 'Branding';

  @override
  String get storeSettings => 'Store settings';

  @override
  String get storeAddProduct => 'Add product';

  @override
  String get storeSave => 'Save';

  @override
  String get storeCreated => 'Store created successfully';

  @override
  String get storeUpdated => 'Store updated successfully';

  @override
  String get storePrice => 'Price in KWD';

  @override
  String get storeStock => 'Stock';

  @override
  String get storeVariants => 'Variants, one name and stock per line';

  @override
  String get storeBanner => 'Banner';

  @override
  String get storeLogo => 'Logo';

  @override
  String get storeTheme => 'Theme color';

  @override
  String get storeName => 'Store name';

  @override
  String get storeDescription => 'Description';

  @override
  String get storePreview => 'Preview storefront';

  @override
  String get storeCrop => 'Use this crop';

  @override
  String get storePhone => 'Phone';

  @override
  String get storeEmail => 'Email';

  @override
  String get storeAvailability => 'Accepting requests';

  @override
  String get storeViews => 'Product views';

  @override
  String get storeCompletedValue => 'Completed request value';

  @override
  String get storeNoPayment => 'No payment was collected.';

  @override
  String get storeEmptyProducts => 'No products yet.';

  @override
  String get storeEmptyOrders => 'No requests yet.';

  @override
  String get storeEmptyOffers => 'No current offers.';

  @override
  String get storeAdminTitle => 'Digital stores';

  @override
  String get storeOwnerId => 'Owner account id';

  @override
  String get storeProvision => 'Create store';

  @override
  String get storeProvisioned => 'Store created.';

  @override
  String get storeAlreadyProvisioned => 'This account already has a store.';

  @override
  String get storeSuspend => 'Suspend';

  @override
  String get storeActivate => 'Activate';

  @override
  String get storeDeactivate => 'Deactivate';

  @override
  String get storeAssign => 'Assign owner';

  @override
  String get storeReports => 'Reports';

  @override
  String get storeAudit => 'Activity log';

  @override
  String get storeArchive => 'Archive';

  @override
  String get storeDelete => 'Delete';

  @override
  String get storeFeature => 'Feature';

  @override
  String get storeQuantity => 'Quantity';

  @override
  String get storeNote => 'Note';

  @override
  String get storeOutOfStock => 'Out of stock';

  @override
  String get storeFailure => 'Could not complete that. Try again.';

  @override
  String get storeRateLimited => 'Too many attempts. Try again later.';

  @override
  String get storeOwnOrder =>
      'You cannot request a product from your own store.';

  @override
  String get storeInsufficient => 'Not enough stock.';

  @override
  String get storeBulk => 'Apply to selected';

  @override
  String get storeCollection => 'Collection';

  @override
  String get storeAddOffer => 'Add offer';

  @override
  String get storeOfferPercent => 'Percentage discount';

  @override
  String get storeOfferFixed => 'Fixed discount';

  @override
  String get storeOfferLimited => 'Limited-time offer';

  @override
  String get storeOfferFeatured => 'Featured campaign';

  @override
  String get storeOfferNew => 'New arrival promotion';

  @override
  String get storeOfferSeasonal => 'Seasonal sale';

  @override
  String get storeExpiredHidden => 'Expired offers stay off the storefront.';

  @override
  String get storeReport => 'Report';

  @override
  String get storeMedia => 'Photos and video';

  @override
  String get storeProductsLabel => 'Products';

  @override
  String get signupBaselineTitle => 'User Count';

  @override
  String get signupBaselineCaption =>
      'This starting figure is an administrative baseline, not a verified user count.';

  @override
  String signupBaselineAdded(int count) {
    return '$count Flutter accounts added after verification';
  }

  @override
  String get signupBaselineUnavailable => 'The counter is not available yet.';

  @override
  String get adminGeneratedListings => 'إدارة الإعلانات المنشأة';

  @override
  String get generatedListingsIntro =>
      'These records are samples. They are not advertisements for items that are available for sale, and they do not represent a merchant. They have no photos and no in-app chat. Each active leaf subcategory receives 600 samples. Deletion removes only these generated records.';

  @override
  String get generatedListingsCategory => 'Category';

  @override
  String get generatedListingsAll => 'All generated listings';

  @override
  String get generatedListingsSearch => 'Search titles';

  @override
  String get generatedListingsGenerate => 'Generate 600 samples';

  @override
  String get generatedListingsGenerateAll => 'Create all listings';

  @override
  String generatedListingsAllProgress(int done, int total) {
    return '$done of $total categories';
  }

  @override
  String get generatedListingsAuthorize => 'Authorize my saved number';

  @override
  String get generatedListingsPoolReady =>
      'An authorized contact number is ready.';

  @override
  String get generatedListingsPoolMissing =>
      'Save your own GCC number in account settings, then authorize it. No number is invented.';

  @override
  String generatedListingsTotal(int count) {
    return '$count generated listings';
  }

  @override
  String get generatedListingsEmpty =>
      'No generated listings match this filter.';

  @override
  String get generatedListingsSelectAll => 'Select all';

  @override
  String get generatedListingsDeleteSelected => 'Delete selected';

  @override
  String get generatedListingsDeleteAll => 'Delete all generated listings';

  @override
  String generatedListingsConfirmDelete(int count) {
    return 'Delete $count generated listings? Genuine advertisements stay.';
  }

  @override
  String get generatedListingsConfirmDeleteAll =>
      'Delete every generated listing in this filter? Genuine advertisements stay.';

  @override
  String get generatedListingsConfirm => 'Delete';

  @override
  String get generatedListingsCancel => 'Cancel';

  @override
  String generatedListingsCreated(int created, int total) {
    return 'Created $created. This category now has $total generated listings.';
  }

  @override
  String generatedListingsDeleted(int count) {
    return 'Deleted $count generated listings.';
  }

  @override
  String get generatedListingsAuthorized =>
      'Your saved number is authorized for sample listings.';

  @override
  String get generatedListingsFailed => 'That could not be completed.';

  @override
  String get generatedListingsMigration =>
      'Apply the signup counter and sample listing migration before using this section.';

  @override
  String get generatedListingsNotOwned =>
      'That number is not your saved contact number.';

  @override
  String get generatedListingsProtected =>
      'Only generated listings can be deleted here.';

  @override
  String get generatedListingsCategoryRequired =>
      'Choose one main category before generating.';

  @override
  String get generatedListingsHasMedia => 'Has media';

  @override
  String get generatedListingsChatOn => 'Chat enabled';

  @override
  String get sampleListingBadge => 'Sample listing';

  @override
  String get pinOfferTitle => 'Pin your listing';

  @override
  String get pinOfferBody =>
      'Your listing appears in the pinned section on the home page for the period you choose.';

  @override
  String get pinOfferPay => 'Payment Coming Soon';

  @override
  String get pinOfferSkip => 'No, Thanks';

  @override
  String get pinOfferLater => 'Pin listing';

  @override
  String get pinOfferPinned => 'Your listing is pinned.';

  @override
  String get pinOfferDraftKept =>
      'Payment was not completed. The listing was not pinned.';

  @override
  String get pinOfferUnavailable =>
      'Apple payment is not available right now. The listing was not pinned.';

  @override
  String get pinOfferIos =>
      'Pin purchases are completed in the ALSOOR SALE app on iPhone after Apple confirms the payment.';

  @override
  String get pinOfferDays => 'days';

  @override
  String get pinOfferOff => 'OFF';

  @override
  String get adminFullscreenAds => 'Full-Screen Ads';

  @override
  String get adminFullscreenAdAdd => 'New campaign';

  @override
  String get adminFullscreenAdEdit => 'Edit campaign';

  @override
  String get adminFullscreenAdTitle => 'Campaign name';

  @override
  String get adminFullscreenAdSize => 'Recommended size: 1080 × 1920 px, 9:16';

  @override
  String get adminFullscreenAdImage => 'Advertising image';

  @override
  String get adminFullscreenAdUrl => 'Destination URL (optional)';

  @override
  String get adminFullscreenAdPriority => 'Display priority';

  @override
  String get adminFullscreenAdFrequency => 'Display frequency';

  @override
  String get adminFullscreenAdSession => 'Once per session';

  @override
  String get adminFullscreenAdDaily => 'Once per day';

  @override
  String get adminFullscreenAdEnabled => 'Enabled';

  @override
  String get adminFullscreenAdOff => 'Off';

  @override
  String get adminFullscreenAdImpressions => 'Impressions';

  @override
  String get adminFullscreenAdClicks => 'Clicks';

  @override
  String get adminFullscreenAdDelete => 'Delete campaign';

  @override
  String get adminFullscreenAdEmpty => 'No campaigns yet.';

  @override
  String get adminFullscreenAdSaved => 'Campaign saved.';
}
