import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
  ];

  /// Application display name
  ///
  /// In en, this message translates to:
  /// **'ALSOOR SALE'**
  String get appTitle;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get navCategories;

  /// No description provided for @navAddAd.
  ///
  /// In en, this message translates to:
  /// **'Add Ad'**
  String get navAddAd;

  /// No description provided for @navChats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get navChats;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @homeHeadline.
  ///
  /// In en, this message translates to:
  /// **'With ALSOOR, Your Ad Is Easier!'**
  String get homeHeadline;

  /// No description provided for @homeSubheadline.
  ///
  /// In en, this message translates to:
  /// **'Featured ads selected for you'**
  String get homeSubheadline;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search cars, apartments, phones…'**
  String get searchHint;

  /// No description provided for @searchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get searchTitle;

  /// No description provided for @searchEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Find what you need'**
  String get searchEmptyTitle;

  /// No description provided for @searchEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Type a keyword to search ads across every category.'**
  String get searchEmptyMessage;

  /// No description provided for @searchNoResultsTitle.
  ///
  /// In en, this message translates to:
  /// **'No results'**
  String get searchNoResultsTitle;

  /// No description provided for @searchNoResultsMessage.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t find ads matching “{query}”.'**
  String searchNoResultsMessage(String query);

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @sectionCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get sectionCategories;

  /// No description provided for @sectionNewestAds.
  ///
  /// In en, this message translates to:
  /// **'Newest ads'**
  String get sectionNewestAds;

  /// No description provided for @sectionRecommendedAds.
  ///
  /// In en, this message translates to:
  /// **'Recommended for you'**
  String get sectionRecommendedAds;

  /// No description provided for @sectionPinnedListings.
  ///
  /// In en, this message translates to:
  /// **'Pinned Listings'**
  String get sectionPinnedListings;

  /// No description provided for @sectionServicesContracting.
  ///
  /// In en, this message translates to:
  /// **'Services & Contracting'**
  String get sectionServicesContracting;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @newestEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No ads yet'**
  String get newestEmptyTitle;

  /// No description provided for @newestEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'New listings will appear here as soon as they\'re posted.'**
  String get newestEmptyMessage;

  /// No description provided for @recommendedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No recommendations yet'**
  String get recommendedEmptyTitle;

  /// No description provided for @recommendedEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Browse categories and we\'ll tailor suggestions for you.'**
  String get recommendedEmptyMessage;

  /// No description provided for @categoryVehicles.
  ///
  /// In en, this message translates to:
  /// **'Vehicles'**
  String get categoryVehicles;

  /// No description provided for @categoryRealEstate.
  ///
  /// In en, this message translates to:
  /// **'Real Estate'**
  String get categoryRealEstate;

  /// No description provided for @categoryElectronics.
  ///
  /// In en, this message translates to:
  /// **'Electronics'**
  String get categoryElectronics;

  /// No description provided for @categoryContracting.
  ///
  /// In en, this message translates to:
  /// **'Contracting'**
  String get categoryContracting;

  /// No description provided for @categoryServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get categoryServices;

  /// No description provided for @categoryCamping.
  ///
  /// In en, this message translates to:
  /// **'Camping'**
  String get categoryCamping;

  /// No description provided for @categorySports.
  ///
  /// In en, this message translates to:
  /// **'Sports'**
  String get categorySports;

  /// No description provided for @categoryAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals'**
  String get categoryAnimals;

  /// No description provided for @categoryFashionFamily.
  ///
  /// In en, this message translates to:
  /// **'Fashion'**
  String get categoryFashionFamily;

  /// No description provided for @categoryChildrensToys.
  ///
  /// In en, this message translates to:
  /// **'Children\'s Toys'**
  String get categoryChildrensToys;

  /// No description provided for @categoryGames.
  ///
  /// In en, this message translates to:
  /// **'Games'**
  String get categoryGames;

  /// No description provided for @categoryAgriculture.
  ///
  /// In en, this message translates to:
  /// **'Agriculture, Nurseries & Gardens'**
  String get categoryAgriculture;

  /// No description provided for @categoryGifts.
  ///
  /// In en, this message translates to:
  /// **'Gifts'**
  String get categoryGifts;

  /// No description provided for @categoryFurniture.
  ///
  /// In en, this message translates to:
  /// **'Furniture'**
  String get categoryFurniture;

  /// No description provided for @categoryJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get categoryJobs;

  /// No description provided for @categoryEducation.
  ///
  /// In en, this message translates to:
  /// **'Education'**
  String get categoryEducation;

  /// No description provided for @categoryMiscellaneous.
  ///
  /// In en, this message translates to:
  /// **'Miscellaneous'**
  String get categoryMiscellaneous;

  /// No description provided for @categoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categoriesTitle;

  /// No description provided for @categoriesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Explore {count} categories'**
  String categoriesSubtitle(int count);

  /// No description provided for @categoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No ads in {category} yet'**
  String categoryEmptyTitle(String category);

  /// No description provided for @categoryEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Be the first to post an ad in this category.'**
  String get categoryEmptyMessage;

  /// No description provided for @categoryNotFound.
  ///
  /// In en, this message translates to:
  /// **'This category doesn\'t exist.'**
  String get categoryNotFound;

  /// No description provided for @postAd.
  ///
  /// In en, this message translates to:
  /// **'Post an ad'**
  String get postAd;

  /// No description provided for @addAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Post your ad'**
  String get addAdTitle;

  /// No description provided for @addAdSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Publish your listing in a few simple steps.'**
  String get addAdSubtitle;

  /// No description provided for @addAdStepCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category'**
  String get addAdStepCategory;

  /// No description provided for @addAdStepDetails.
  ///
  /// In en, this message translates to:
  /// **'Add photos, price and details'**
  String get addAdStepDetails;

  /// No description provided for @addAdStepPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish and chat with buyers'**
  String get addAdStepPublish;

  /// No description provided for @addAdStart.
  ///
  /// In en, this message translates to:
  /// **'Get started'**
  String get addAdStart;

  /// No description provided for @addAdSelectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get addAdSelectCategory;

  /// No description provided for @comingSoon.
  ///
  /// In en, this message translates to:
  /// **'This feature is coming soon.'**
  String get comingSoon;

  /// No description provided for @chatsTitle.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chatsTitle;

  /// No description provided for @chatsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get chatsEmptyTitle;

  /// No description provided for @chatsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'When you contact someone or receive a message, it will appear here.'**
  String get chatsEmptyMessage;

  /// No description provided for @chatHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get chatHint;

  /// No description provided for @chatSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get chatSending;

  /// No description provided for @chatSendFailed.
  ///
  /// In en, this message translates to:
  /// **'Message was not sent.'**
  String get chatSendFailed;

  /// No description provided for @leaveDraftTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this screen?'**
  String get leaveDraftTitle;

  /// No description provided for @leaveDraftBody.
  ///
  /// In en, this message translates to:
  /// **'Your unsaved text will be lost.'**
  String get leaveDraftBody;

  /// No description provided for @leaveDraftStay.
  ///
  /// In en, this message translates to:
  /// **'Stay'**
  String get leaveDraftStay;

  /// No description provided for @leaveDraftLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leaveDraftLeave;

  /// No description provided for @chatEarlier.
  ///
  /// In en, this message translates to:
  /// **'Earlier messages'**
  String get chatEarlier;

  /// No description provided for @chatSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get chatSend;

  /// No description provided for @chatThreadEmpty.
  ///
  /// In en, this message translates to:
  /// **'Send a message to start the conversation.'**
  String get chatThreadEmpty;

  /// No description provided for @chatAttachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get chatAttachment;

  /// No description provided for @chatConversation.
  ///
  /// In en, this message translates to:
  /// **'Conversation'**
  String get chatConversation;

  /// No description provided for @chatTyping.
  ///
  /// In en, this message translates to:
  /// **'Typing...'**
  String get chatTyping;

  /// No description provided for @chatOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get chatOnline;

  /// No description provided for @chatOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get chatOffline;

  /// No description provided for @chatLastSeen.
  ///
  /// In en, this message translates to:
  /// **'Last seen {time}'**
  String chatLastSeen(String time);

  /// No description provided for @chatAdd.
  ///
  /// In en, this message translates to:
  /// **'New chat'**
  String get chatAdd;

  /// No description provided for @chatDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete conversation'**
  String get chatDelete;

  /// No description provided for @chatDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this conversation?'**
  String get chatDeleteTitle;

  /// No description provided for @chatDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'It disappears from your chats. The other person keeps the messages.'**
  String get chatDeleteBody;

  /// No description provided for @chatDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the conversation.'**
  String get chatDeleteFailed;

  /// No description provided for @chatBlock.
  ///
  /// In en, this message translates to:
  /// **'Block'**
  String get chatBlock;

  /// No description provided for @chatUnblock.
  ///
  /// In en, this message translates to:
  /// **'Unblock'**
  String get chatUnblock;

  /// No description provided for @chatBlocked.
  ///
  /// In en, this message translates to:
  /// **'You blocked this person. Messages stay closed until you unblock them.'**
  String get chatBlocked;

  /// No description provided for @chatBlockFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the block.'**
  String get chatBlockFailed;

  /// No description provided for @chatBlockTitle.
  ///
  /// In en, this message translates to:
  /// **'Block this person?'**
  String get chatBlockTitle;

  /// No description provided for @chatBlockBody.
  ///
  /// In en, this message translates to:
  /// **'You will not be able to message each other. Existing messages stay in the conversation.'**
  String get chatBlockBody;

  /// No description provided for @chatMessagingClosed.
  ///
  /// In en, this message translates to:
  /// **'Messages are closed.'**
  String get chatMessagingClosed;

  /// No description provided for @reportListing.
  ///
  /// In en, this message translates to:
  /// **'Report listing'**
  String get reportListing;

  /// No description provided for @reportUser.
  ///
  /// In en, this message translates to:
  /// **'Report user'**
  String get reportUser;

  /// No description provided for @reportDetails.
  ///
  /// In en, this message translates to:
  /// **'Details (optional)'**
  String get reportDetails;

  /// No description provided for @reportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get reportSubmit;

  /// No description provided for @reportSent.
  ///
  /// In en, this message translates to:
  /// **'Report sent. A moderator can review it.'**
  String get reportSent;

  /// No description provided for @reportAlready.
  ///
  /// In en, this message translates to:
  /// **'You already reported this.'**
  String get reportAlready;

  /// No description provided for @reportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send the report. Try again.'**
  String get reportFailed;

  /// No description provided for @reportSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to report'**
  String get reportSignInTitle;

  /// No description provided for @reportSignInBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in to send this report. You will return to the listing.'**
  String get reportSignInBody;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonFraud.
  ///
  /// In en, this message translates to:
  /// **'Fraud'**
  String get reportReasonFraud;

  /// No description provided for @reportReasonProhibited.
  ///
  /// In en, this message translates to:
  /// **'Prohibited item'**
  String get reportReasonProhibited;

  /// No description provided for @reportReasonOffensive.
  ///
  /// In en, this message translates to:
  /// **'Offensive'**
  String get reportReasonOffensive;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonCategory.
  ///
  /// In en, this message translates to:
  /// **'Wrong category'**
  String get reportReasonCategory;

  /// No description provided for @reportReasonDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get reportReasonDuplicate;

  /// No description provided for @reportReasonMisleading.
  ///
  /// In en, this message translates to:
  /// **'Misleading'**
  String get reportReasonMisleading;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportReasonOther;

  /// No description provided for @blockedUsers.
  ///
  /// In en, this message translates to:
  /// **'Blocked Users'**
  String get blockedUsers;

  /// No description provided for @blockedUsersEmpty.
  ///
  /// In en, this message translates to:
  /// **'You have not blocked anyone.'**
  String get blockedUsersEmpty;

  /// No description provided for @blockedUsersFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load blocked users. Try again.'**
  String get blockedUsersFailed;

  /// No description provided for @chatPreviewEmpty.
  ///
  /// In en, this message translates to:
  /// **'No messages yet'**
  String get chatPreviewEmpty;

  /// No description provided for @chatSearchHint.
  ///
  /// In en, this message translates to:
  /// **'Search by name'**
  String get chatSearchHint;

  /// No description provided for @chatSearchEmpty.
  ///
  /// In en, this message translates to:
  /// **'No matching people'**
  String get chatSearchEmpty;

  /// No description provided for @sellerFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get sellerFollow;

  /// No description provided for @sellerUnfollow.
  ///
  /// In en, this message translates to:
  /// **'Unfollow'**
  String get sellerUnfollow;

  /// No description provided for @sellerFollowers.
  ///
  /// In en, this message translates to:
  /// **'{count} followers'**
  String sellerFollowers(int count);

  /// No description provided for @sellerFollowFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update following. Try again.'**
  String get sellerFollowFailed;

  /// No description provided for @sellerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This profile is not available.'**
  String get sellerUnavailable;

  /// No description provided for @sellerListings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get sellerListings;

  /// No description provided for @sellerListingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No public listings yet.'**
  String get sellerListingsEmpty;

  /// No description provided for @browseAds.
  ///
  /// In en, this message translates to:
  /// **'Browse ads'**
  String get browseAds;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileTitle;

  /// No description provided for @profileGuest.
  ///
  /// In en, this message translates to:
  /// **'Guest'**
  String get profileGuest;

  /// No description provided for @profileGuestSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to manage your ads, favorites and messages.'**
  String get profileGuestSubtitle;

  /// No description provided for @profileVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get profileVerified;

  /// No description provided for @profileEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get profileEdit;

  /// No description provided for @profileSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get profileSave;

  /// No description provided for @listingReactionOwn.
  ///
  /// In en, this message translates to:
  /// **'You can\'t react to your own listing.'**
  String get listingReactionOwn;

  /// No description provided for @listingReactionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update the reaction. Try again.'**
  String get listingReactionFailed;

  /// No description provided for @listingLikeOnce.
  ///
  /// In en, this message translates to:
  /// **'A like is permanent and cannot be removed.'**
  String get listingLikeOnce;

  /// No description provided for @remoteMaintenance.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR is under maintenance. Please try again soon.'**
  String get remoteMaintenance;

  /// No description provided for @adminRemoteConfig.
  ///
  /// In en, this message translates to:
  /// **'Remote app'**
  String get adminRemoteConfig;

  /// No description provided for @adminRemoteConfigHelp.
  ///
  /// In en, this message translates to:
  /// **'These switches change content the installed app already knows how to show. They do not download or run new code.'**
  String get adminRemoteConfigHelp;

  /// No description provided for @adminRemoteSaved.
  ///
  /// In en, this message translates to:
  /// **'Remote settings saved.'**
  String get adminRemoteSaved;

  /// No description provided for @adminShowHomeSlogan.
  ///
  /// In en, this message translates to:
  /// **'Show Homepage Slogan'**
  String get adminShowHomeSlogan;

  /// No description provided for @adminRemoteAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Announcement'**
  String get adminRemoteAnnouncement;

  /// No description provided for @adminRemotePromo.
  ///
  /// In en, this message translates to:
  /// **'Promotion'**
  String get adminRemotePromo;

  /// No description provided for @adminRemoteHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden categories, sections, and features'**
  String get adminRemoteHidden;

  /// No description provided for @profileEditSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile updated.'**
  String get profileEditSaved;

  /// No description provided for @profileEditFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update your profile. Try again.'**
  String get profileEditFailed;

  /// No description provided for @profileBio.
  ///
  /// In en, this message translates to:
  /// **'Bio'**
  String get profileBio;

  /// No description provided for @profileBioTooLong.
  ///
  /// In en, this message translates to:
  /// **'Bio must be 500 characters or fewer.'**
  String get profileBioTooLong;

  /// No description provided for @profilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// No description provided for @profilePhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This photo is larger than 2 MB.'**
  String get profilePhotoTooLarge;

  /// No description provided for @profileMyListings.
  ///
  /// In en, this message translates to:
  /// **'My Listings'**
  String get profileMyListings;

  /// No description provided for @profileFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get profileFollowers;

  /// No description provided for @profileRating.
  ///
  /// In en, this message translates to:
  /// **'Rating'**
  String get profileRating;

  /// No description provided for @profileLikes.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get profileLikes;

  /// No description provided for @profileNoRatings.
  ///
  /// In en, this message translates to:
  /// **'No ratings yet'**
  String get profileNoRatings;

  /// No description provided for @profileFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get profileFollowing;

  /// No description provided for @profileSavedSearches.
  ///
  /// In en, this message translates to:
  /// **'Saved Searches'**
  String get profileSavedSearches;

  /// No description provided for @profileSavedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No saved searches'**
  String get profileSavedEmptyTitle;

  /// No description provided for @profileSavedEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Searches you save will appear here.'**
  String get profileSavedEmptyMessage;

  /// No description provided for @profileSavedDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get profileSavedDelete;

  /// No description provided for @profileSavedDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this saved search?'**
  String get profileSavedDeleteConfirm;

  /// No description provided for @profileAccountSettings.
  ///
  /// In en, this message translates to:
  /// **'Account Settings'**
  String get profileAccountSettings;

  /// No description provided for @signIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get signIn;

  /// No description provided for @profileGuestSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get profileGuestSignIn;

  /// No description provided for @profileGuestCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get profileGuestCreateAccount;

  /// No description provided for @myAds.
  ///
  /// In en, this message translates to:
  /// **'My ads'**
  String get myAds;

  /// No description provided for @favorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get favorites;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @changeLanguage.
  ///
  /// In en, this message translates to:
  /// **'Change language'**
  String get changeLanguage;

  /// No description provided for @languageEnglish.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageArabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get languageArabic;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About ALSOOR'**
  String get about;

  /// No description provided for @version.
  ///
  /// In en, this message translates to:
  /// **'Version {version}'**
  String version(String version);

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'The page you\'re looking for doesn\'t exist.'**
  String get notFoundMessage;

  /// No description provided for @backToHome.
  ///
  /// In en, this message translates to:
  /// **'Back to home'**
  String get backToHome;

  /// No description provided for @authSignInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get authSignInTitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegisterTitle;

  /// No description provided for @authFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get authFullName;

  /// No description provided for @authEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get authPassword;

  /// No description provided for @authConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get authConfirmPassword;

  /// No description provided for @authForgotPassword.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get authForgotPassword;

  /// No description provided for @authCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get authCreateAccount;

  /// No description provided for @authHaveAccount.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get authHaveAccount;

  /// No description provided for @authRegisterAction.
  ///
  /// In en, this message translates to:
  /// **'Create account'**
  String get authRegisterAction;

  /// No description provided for @authConsentLead.
  ///
  /// In en, this message translates to:
  /// **'I agree to the '**
  String get authConsentLead;

  /// No description provided for @authConsentMiddle.
  ///
  /// In en, this message translates to:
  /// **' and '**
  String get authConsentMiddle;

  /// No description provided for @authConsentEnd.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get authConsentEnd;

  /// No description provided for @authTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get authTermsLink;

  /// No description provided for @authPrivacyLink.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get authPrivacyLink;

  /// No description provided for @authLegalConsentRequired.
  ///
  /// In en, this message translates to:
  /// **'Agree to the Terms of Service and Privacy Policy to create an account.'**
  String get authLegalConsentRequired;

  /// No description provided for @authPasswordHelper.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters. Letters, numbers, or both.'**
  String get authPasswordHelper;

  /// No description provided for @authForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get authForgotTitle;

  /// No description provided for @authForgotMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter your email and we\'ll send a link to choose a new password.'**
  String get authForgotMessage;

  /// No description provided for @authSendResetLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get authSendResetLink;

  /// No description provided for @authResetEmailSent.
  ///
  /// In en, this message translates to:
  /// **'Check your email for a reset link, then open it on this device.'**
  String get authResetEmailSent;

  /// No description provided for @authVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email'**
  String get authVerifyTitle;

  /// No description provided for @authVerifyMessage.
  ///
  /// In en, this message translates to:
  /// **'We sent a confirmation email to {email}.'**
  String authVerifyMessage(String email);

  /// No description provided for @authVerifyMessageNoEmail.
  ///
  /// In en, this message translates to:
  /// **'Check your email for the ALSOOR confirmation.'**
  String get authVerifyMessageNoEmail;

  /// No description provided for @authResendEmail.
  ///
  /// In en, this message translates to:
  /// **'Resend email'**
  String get authResendEmail;

  /// No description provided for @authResendSent.
  ///
  /// In en, this message translates to:
  /// **'A new confirmation email was sent.'**
  String get authResendSent;

  /// No description provided for @authOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get authOtpLabel;

  /// No description provided for @authOtpVerify.
  ///
  /// In en, this message translates to:
  /// **'Confirm code'**
  String get authOtpVerify;

  /// No description provided for @authVerifyLinkHint.
  ///
  /// In en, this message translates to:
  /// **'If the email shows a 6-digit code, enter it below. That code expires in one hour. If it shows a confirmation link, open the link on this device.'**
  String get authVerifyLinkHint;

  /// No description provided for @authOtpInvalid.
  ///
  /// In en, this message translates to:
  /// **'That code is incorrect. Check the digits and try again.'**
  String get authOtpInvalid;

  /// No description provided for @authOtpExpired.
  ///
  /// In en, this message translates to:
  /// **'That code has expired. Request a new one.'**
  String get authOtpExpired;

  /// No description provided for @authOtpUsed.
  ///
  /// In en, this message translates to:
  /// **'That code was already used. Request a new one.'**
  String get authOtpUsed;

  /// No description provided for @authChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get authChangeEmail;

  /// No description provided for @authResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds}s'**
  String authResendIn(int seconds);

  /// No description provided for @authBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get authBackToSignIn;

  /// No description provided for @authResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password'**
  String get authResetTitle;

  /// No description provided for @authResetMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a new password for your account.'**
  String get authResetMessage;

  /// No description provided for @authUpdatePassword.
  ///
  /// In en, this message translates to:
  /// **'Update password'**
  String get authUpdatePassword;

  /// No description provided for @authSignOut.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get authSignOut;

  /// No description provided for @accountDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get accountDelete;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete account?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the account and cannot be undone.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteNoteListings.
  ///
  /// In en, this message translates to:
  /// **'Personal listings, follows, and favorites are removed.'**
  String get accountDeleteNoteListings;

  /// No description provided for @accountDeleteNoteCompany.
  ///
  /// In en, this message translates to:
  /// **'Company listings move to the company owner.'**
  String get accountDeleteNoteCompany;

  /// No description provided for @accountDeleteNoteMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages you sent stay, without your name.'**
  String get accountDeleteNoteMessages;

  /// No description provided for @accountDeleteNoteBlocked.
  ///
  /// In en, this message translates to:
  /// **'A company owner or the administrator is not deleted.'**
  String get accountDeleteNoteBlocked;

  /// No description provided for @accountDeletePassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get accountDeletePassword;

  /// No description provided for @accountDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the account.'**
  String get accountDeleteFailed;

  /// No description provided for @accountDeleteOwnsCompany.
  ///
  /// In en, this message translates to:
  /// **'This account owns a company, so it was not deleted.'**
  String get accountDeleteOwnsCompany;

  /// No description provided for @accountDeleteIsAdmin.
  ///
  /// In en, this message translates to:
  /// **'The administrator account was not deleted.'**
  String get accountDeleteIsAdmin;

  /// No description provided for @accountDeleteSucceeded.
  ///
  /// In en, this message translates to:
  /// **'The account was deleted.'**
  String get accountDeleteSucceeded;

  /// No description provided for @subcategoryAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get subcategoryAll;

  /// No description provided for @attributeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get attributeOther;

  /// No description provided for @authSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign out?'**
  String get authSignOutTitle;

  /// No description provided for @authSignOutMessage.
  ///
  /// In en, this message translates to:
  /// **'You\'ll need to sign in again to post ads, chat, or open private account pages.'**
  String get authSignOutMessage;

  /// No description provided for @authCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get authCancel;

  /// No description provided for @authRequiredTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in required'**
  String get authRequiredTitle;

  /// No description provided for @addAdAuthMessage.
  ///
  /// In en, this message translates to:
  /// **'Sign in to post an ad.'**
  String get addAdAuthMessage;

  /// No description provided for @chatsAuthMessage.
  ///
  /// In en, this message translates to:
  /// **'Sign in to read and send messages.'**
  String get chatsAuthMessage;

  /// No description provided for @authCallbackTitle.
  ///
  /// In en, this message translates to:
  /// **'Finishing sign-in'**
  String get authCallbackTitle;

  /// No description provided for @authCallbackMessage.
  ///
  /// In en, this message translates to:
  /// **'Confirming your link with ALSOOR.'**
  String get authCallbackMessage;

  /// No description provided for @authCallbackMissing.
  ///
  /// In en, this message translates to:
  /// **'This screen opens from an email link. Request a new one if it didn\'t arrive.'**
  String get authCallbackMissing;

  /// No description provided for @authCallbackFailed.
  ///
  /// In en, this message translates to:
  /// **'This link could not be confirmed.'**
  String get authCallbackFailed;

  /// No description provided for @authEmailVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get authEmailVerified;

  /// No description provided for @authEmailNotVerified.
  ///
  /// In en, this message translates to:
  /// **'Email not verified'**
  String get authEmailNotVerified;

  /// No description provided for @authAccountRestricted.
  ///
  /// In en, this message translates to:
  /// **'Account restricted'**
  String get authAccountRestricted;

  /// No description provided for @authAccountRestrictedMessage.
  ///
  /// In en, this message translates to:
  /// **'Suspended or banned accounts can\'t post ads or use chats.'**
  String get authAccountRestrictedMessage;

  /// No description provided for @authProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Your profile isn\'t available yet.'**
  String get authProfileUnavailable;

  /// No description provided for @authRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get authRetry;

  /// No description provided for @authNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Sign-in isn\'t available in this build. Supabase credentials were not provided.'**
  String get authNotConfigured;

  /// No description provided for @authInvalidCredentials.
  ///
  /// In en, this message translates to:
  /// **'Email or password is incorrect.'**
  String get authInvalidCredentials;

  /// No description provided for @authEmailNotConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email before signing in.'**
  String get authEmailNotConfirmed;

  /// No description provided for @authEmailInUse.
  ///
  /// In en, this message translates to:
  /// **'An account with this email already exists. Sign in or reset your password.'**
  String get authEmailInUse;

  /// No description provided for @authWeakPassword.
  ///
  /// In en, this message translates to:
  /// **'Use at least 10 characters with upper and lower case letters and a number.'**
  String get authWeakPassword;

  /// No description provided for @authRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get authRateLimited;

  /// No description provided for @authNetwork.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t reach ALSOOR. Check your connection and try again.'**
  String get authNetwork;

  /// No description provided for @authSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Sign in again.'**
  String get authSessionExpired;

  /// No description provided for @authSamePassword.
  ///
  /// In en, this message translates to:
  /// **'Choose a password you haven\'t used before.'**
  String get authSamePassword;

  /// No description provided for @authLinkExpired.
  ///
  /// In en, this message translates to:
  /// **'This link has expired. Request a new one.'**
  String get authLinkExpired;

  /// No description provided for @authSameDevice.
  ///
  /// In en, this message translates to:
  /// **'Open the link on the same device that requested it.'**
  String get authSameDevice;

  /// No description provided for @authSignupDisabled.
  ///
  /// In en, this message translates to:
  /// **'New accounts are not being accepted right now.'**
  String get authSignupDisabled;

  /// No description provided for @authGenericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get authGenericError;

  /// No description provided for @authNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your name.'**
  String get authNameRequired;

  /// No description provided for @authNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Name must be 80 characters or fewer.'**
  String get authNameTooLong;

  /// No description provided for @authEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your email.'**
  String get authEmailRequired;

  /// No description provided for @authEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a password.'**
  String get authPasswordRequired;

  /// No description provided for @authPasswordTooShort.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get authPasswordTooShort;

  /// No description provided for @authPasswordComplexity.
  ///
  /// In en, this message translates to:
  /// **'Use letters, numbers, or both.'**
  String get authPasswordComplexity;

  /// No description provided for @authPasswordMismatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords do not match.'**
  String get authPasswordMismatch;

  /// No description provided for @authShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get authShowPassword;

  /// No description provided for @authHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get authHidePassword;

  /// No description provided for @addAdFieldTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get addAdFieldTitle;

  /// No description provided for @addAdFieldDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get addAdFieldDescription;

  /// No description provided for @addAdFieldPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (KWD)'**
  String get addAdFieldPrice;

  /// No description provided for @addAdPriceHelper.
  ///
  /// In en, this message translates to:
  /// **'Enter the price in Kuwaiti dinars.'**
  String get addAdPriceHelper;

  /// No description provided for @addAdFieldCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get addAdFieldCountry;

  /// No description provided for @addAdFieldLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get addAdFieldLocation;

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get fieldRequired;

  /// No description provided for @fieldOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get fieldOptional;

  /// No description provided for @addAdSectionCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get addAdSectionCategory;

  /// No description provided for @addAdFieldSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get addAdFieldSubcategory;

  /// No description provided for @addAdFieldMap.
  ///
  /// In en, this message translates to:
  /// **'Map pin'**
  String get addAdFieldMap;

  /// No description provided for @addAdSectionDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get addAdSectionDetails;

  /// No description provided for @addAdSectionLocation.
  ///
  /// In en, this message translates to:
  /// **'Country and location'**
  String get addAdSectionLocation;

  /// No description provided for @addAdSectionContact.
  ///
  /// In en, this message translates to:
  /// **'Contact'**
  String get addAdSectionContact;

  /// No description provided for @addAdAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add a photo'**
  String get addAdAddPhoto;

  /// No description provided for @addAdChangePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get addAdChangePhoto;

  /// No description provided for @addAdPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish listing'**
  String get addAdPublish;

  /// No description provided for @addAdPublishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing…'**
  String get addAdPublishing;

  /// No description provided for @addAdPublished.
  ///
  /// In en, this message translates to:
  /// **'Your ad is published.'**
  String get addAdPublished;

  /// No description provided for @addAdRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get addAdRetry;

  /// No description provided for @addAdCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get addAdCategoryRequired;

  /// No description provided for @addAdTitleInvalid.
  ///
  /// In en, this message translates to:
  /// **'Title must be 3 to 120 characters.'**
  String get addAdTitleInvalid;

  /// No description provided for @addAdDescriptionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a description of up to 5000 characters.'**
  String get addAdDescriptionInvalid;

  /// No description provided for @addAdPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a price from 0 to 999999999.999 KWD.'**
  String get addAdPriceInvalid;

  /// No description provided for @addAdCountryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a country.'**
  String get addAdCountryRequired;

  /// No description provided for @addAdLocationRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a location.'**
  String get addAdLocationRequired;

  /// No description provided for @addAdImageRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a photo.'**
  String get addAdImageRequired;

  /// No description provided for @addAdImageTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Photos must be 8 MB or smaller.'**
  String get addAdImageTooLarge;

  /// No description provided for @addAdImageType.
  ///
  /// In en, this message translates to:
  /// **'Use a JPEG, PNG, WebP, or HEIC photo.'**
  String get addAdImageType;

  /// No description provided for @addAdPhotoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The photo could not be opened.'**
  String get addAdPhotoUnavailable;

  /// No description provided for @addAdAttributeRequired.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get addAdAttributeRequired;

  /// No description provided for @addAdMissingFields.
  ///
  /// In en, this message translates to:
  /// **'Complete the following fields:'**
  String get addAdMissingFields;

  /// No description provided for @vehicleModel.
  ///
  /// In en, this message translates to:
  /// **'Car model'**
  String get vehicleModel;

  /// No description provided for @addAdAttributeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid value.'**
  String get addAdAttributeInvalid;

  /// No description provided for @addAdNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'Posting isn\'t available in this build. Supabase credentials were not provided.'**
  String get addAdNotConfigured;

  /// No description provided for @addAdNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to publish an ad.'**
  String get addAdNotSignedIn;

  /// No description provided for @addAdDuplicate.
  ///
  /// In en, this message translates to:
  /// **'You already have an ad with this title and description.'**
  String get addAdDuplicate;

  /// No description provided for @addAdLimit.
  ///
  /// In en, this message translates to:
  /// **'The active listing limit has been reached.'**
  String get addAdLimit;

  /// No description provided for @addAdLocationMismatch.
  ///
  /// In en, this message translates to:
  /// **'That location is not in the selected country.'**
  String get addAdLocationMismatch;

  /// No description provided for @addAdCategoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This category is not available.'**
  String get addAdCategoryUnavailable;

  /// No description provided for @addAdMissingAttribute.
  ///
  /// In en, this message translates to:
  /// **'Fill in the required details for this category.'**
  String get addAdMissingAttribute;

  /// No description provided for @addAdRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many ads were posted just now. Try again later.'**
  String get addAdRateLimited;

  /// No description provided for @addAdRestricted.
  ///
  /// In en, this message translates to:
  /// **'This account cannot publish ads.'**
  String get addAdRestricted;

  /// No description provided for @addAdNetwork.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get addAdNetwork;

  /// No description provided for @addAdImageRejected.
  ///
  /// In en, this message translates to:
  /// **'Use a JPEG, PNG, WebP, or HEIC photo of 8 MB or less.'**
  String get addAdImageRejected;

  /// No description provided for @addAdMediaRejected.
  ///
  /// In en, this message translates to:
  /// **'The photo or video was rejected. Check the type and size, then try again.'**
  String get addAdMediaRejected;

  /// No description provided for @addAdFailed.
  ///
  /// In en, this message translates to:
  /// **'The ad could not be published. Try again.'**
  String get addAdFailed;

  /// No description provided for @addAdAddMorePhotos.
  ///
  /// In en, this message translates to:
  /// **'Add more photos'**
  String get addAdAddMorePhotos;

  /// No description provided for @addAdTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get addAdTakePhoto;

  /// No description provided for @addAdAddVideo.
  ///
  /// In en, this message translates to:
  /// **'Add a video'**
  String get addAdAddVideo;

  /// No description provided for @addAdRecordVideo.
  ///
  /// In en, this message translates to:
  /// **'Record a video'**
  String get addAdRecordVideo;

  /// No description provided for @addAdChangeVideo.
  ///
  /// In en, this message translates to:
  /// **'Change video'**
  String get addAdChangeVideo;

  /// No description provided for @addAdRemoveMedia.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get addAdRemoveMedia;

  /// No description provided for @addAdPhotosHelper.
  ///
  /// In en, this message translates to:
  /// **'Add 1 to 5 photos. One video is optional.'**
  String get addAdPhotosHelper;

  /// No description provided for @addAdPhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of 5 photos'**
  String addAdPhotoCount(int count);

  /// No description provided for @addAdTooManyPhotos.
  ///
  /// In en, this message translates to:
  /// **'Maximum 5 images per listing.'**
  String get addAdTooManyPhotos;

  /// No description provided for @addAdVideoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'Videos must be 100 MB or smaller.'**
  String get addAdVideoTooLarge;

  /// No description provided for @addAdVideoType.
  ///
  /// In en, this message translates to:
  /// **'Use an MP4 or MOV video.'**
  String get addAdVideoType;

  /// No description provided for @addAdVideoTooLong.
  ///
  /// In en, this message translates to:
  /// **'Maximum video duration is 30 seconds.'**
  String get addAdVideoTooLong;

  /// No description provided for @addAdVideoUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The video could not be opened.'**
  String get addAdVideoUnavailable;

  /// No description provided for @addAdPermissionDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow photo, camera, or microphone access in Settings to add media.'**
  String get addAdPermissionDenied;

  /// No description provided for @addAdOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get addAdOpenSettings;

  /// No description provided for @addAdUploadProgress.
  ///
  /// In en, this message translates to:
  /// **'Uploading {completed} of {total}'**
  String addAdUploadProgress(int completed, int total);

  /// No description provided for @addAdMapTitle.
  ///
  /// In en, this message translates to:
  /// **'Map location'**
  String get addAdMapTitle;

  /// No description provided for @addAdMapHelper.
  ///
  /// In en, this message translates to:
  /// **'Search for an address, use your current location, or tap the map. The pin is optional.'**
  String get addAdMapHelper;

  /// No description provided for @addAdAddressLabel.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get addAdAddressLabel;

  /// No description provided for @addAdAddressHint.
  ///
  /// In en, this message translates to:
  /// **'Search in Arabic or English'**
  String get addAdAddressHint;

  /// No description provided for @addAdAddressNoResults.
  ///
  /// In en, this message translates to:
  /// **'No matching addresses.'**
  String get addAdAddressNoResults;

  /// No description provided for @addAdAddressFailed.
  ///
  /// In en, this message translates to:
  /// **'Address search is unavailable. You can still drop a pin on the map.'**
  String get addAdAddressFailed;

  /// No description provided for @addAdUseLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get addAdUseLocation;

  /// No description provided for @addAdClearPin.
  ///
  /// In en, this message translates to:
  /// **'Remove pin'**
  String get addAdClearPin;

  /// No description provided for @addAdLocationDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow location access to use your current position. You can still drop a pin on the map.'**
  String get addAdLocationDenied;

  /// No description provided for @addAdLocationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Current location is unavailable. Drop a pin on the map instead.'**
  String get addAdLocationUnavailable;

  /// No description provided for @listingPriceOnRequest.
  ///
  /// In en, this message translates to:
  /// **'Price on Request'**
  String get listingPriceOnRequest;

  /// No description provided for @listingPriceNotSpecified.
  ///
  /// In en, this message translates to:
  /// **'Price not specified'**
  String get listingPriceNotSpecified;

  /// No description provided for @listingNotFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Ad unavailable'**
  String get listingNotFoundTitle;

  /// No description provided for @listingNotFoundMessage.
  ///
  /// In en, this message translates to:
  /// **'This ad is no longer published.'**
  String get listingNotFoundMessage;

  /// No description provided for @similarListings.
  ///
  /// In en, this message translates to:
  /// **'Similar Listings'**
  String get similarListings;

  /// No description provided for @listingVideoLabel.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get listingVideoLabel;

  /// No description provided for @listingPlayVideo.
  ///
  /// In en, this message translates to:
  /// **'Play video'**
  String get listingPlayVideo;

  /// No description provided for @listingPauseVideo.
  ///
  /// In en, this message translates to:
  /// **'Pause video'**
  String get listingPauseVideo;

  /// No description provided for @listingPhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{current} of {total}'**
  String listingPhotoCount(int current, int total);

  /// No description provided for @adsLoadFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Ads could not be loaded'**
  String get adsLoadFailedTitle;

  /// No description provided for @adsLoadFailedMessage.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get adsLoadFailedMessage;

  /// No description provided for @adsLoadQuotaMessage.
  ///
  /// In en, this message translates to:
  /// **'The listings are still saved. Supabase has reached its free-plan data limit, so ads cannot be loaded until that limit resets.'**
  String get adsLoadQuotaMessage;

  /// No description provided for @menuOpen.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get menuOpen;

  /// No description provided for @menuClose.
  ///
  /// In en, this message translates to:
  /// **'Close menu'**
  String get menuClose;

  /// No description provided for @menuGuestHint.
  ///
  /// In en, this message translates to:
  /// **'Sign in to open favorites, ads, follows, notifications, and support.'**
  String get menuGuestHint;

  /// No description provided for @menuAbout.
  ///
  /// In en, this message translates to:
  /// **'About us'**
  String get menuAbout;

  /// No description provided for @menuDeveloper.
  ///
  /// In en, this message translates to:
  /// **'About the developer'**
  String get menuDeveloper;

  /// No description provided for @menuDeveloperTitle.
  ///
  /// In en, this message translates to:
  /// **'About the developer'**
  String get menuDeveloperTitle;

  /// No description provided for @menuDeveloperName.
  ///
  /// In en, this message translates to:
  /// **'عبدالرحمن الشبلاوي'**
  String get menuDeveloperName;

  /// No description provided for @menuDeveloperApp.
  ///
  /// In en, this message translates to:
  /// **'السور | ALSOOR'**
  String get menuDeveloperApp;

  /// No description provided for @menuDeveloperRole.
  ///
  /// In en, this message translates to:
  /// **'Developer of ALSOOR | السور'**
  String get menuDeveloperRole;

  /// No description provided for @menuDeveloperWebsite.
  ///
  /// In en, this message translates to:
  /// **'https://vyron.me'**
  String get menuDeveloperWebsite;

  /// No description provided for @menuDeveloperBody.
  ///
  /// In en, this message translates to:
  /// **'The ALSOOR project started from an ambitious vision to offer a modern, complete buying and selling experience that brings together ease of use, professional design, and modern technology.\n\nThe developer عبدالرحمن الشبلاوي seeks to build innovative digital solutions, with a focus on quality, performance, and continually improving the user experience.\n\nFrom a simple idea to a platform with a large ambition.'**
  String get menuDeveloperBody;

  /// No description provided for @menuAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About ALSOOR'**
  String get menuAboutTitle;

  /// No description provided for @menuAboutBody.
  ///
  /// In en, this message translates to:
  /// **'About ALSOOR\nALSOOR is a classifieds marketplace for people and businesses. It is a place to browse public listings, publish your own, and reach the other person inside the app. Public listings are shown in the marketplace.\n\nHow it works\nBuyers look through what is offered. Sellers describe what they have. ALSOOR provides the listing, the conversation, and the account. It does not buy or sell the items, and it does not hold payment for them.\n\nFree listings\nPublishing a listing does not charge a listing fee in the app. Publishing is not limited by the number of active listings. A company listing still requires an approved company.\n\nListing duration\nA published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age.\n\nCategories\nEvery listing belongs to one of sixteen categories: Vehicles, Real Estate, Electronics, Contracting, Services, Camping, Sports, Animals, Fashion, Children\'s Toys, Agriculture, Nurseries & Gardens, Gifts, Furniture, Jobs, Education, or Miscellaneous.\n\nCommunication\nA signed-in user can message another signed-in user from a listing or from that person\'s profile. Following is not required. A published phone number can be used to call or open WhatsApp. Guests can browse. Posting, following, and messaging require an account.\n\nSafety and moderation\nA listing is public only while it is active. ALSOOR can hide a listing or suspend an account that breaks the terms, including fraudulent or prohibited content. Favorites, follows, and messages stay with the account that created them. The app is available in Arabic and English, and in a light, dark, or system appearance.\n\nSupport and privacy\nQuestions, privacy requests, and account help go to Technical support inside the app. ALSOOR has not published a company registration number or a postal address here.'**
  String get menuAboutBody;

  /// No description provided for @menuFollows.
  ///
  /// In en, this message translates to:
  /// **'Followers and following'**
  String get menuFollows;

  /// No description provided for @menuFollowers.
  ///
  /// In en, this message translates to:
  /// **'Followers'**
  String get menuFollowers;

  /// No description provided for @menuFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get menuFollowing;

  /// No description provided for @menuFollowersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No followers yet.'**
  String get menuFollowersEmpty;

  /// No description provided for @menuFollowingEmpty.
  ///
  /// In en, this message translates to:
  /// **'You are not following anyone yet.'**
  String get menuFollowingEmpty;

  /// No description provided for @menuProfileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Profile unavailable'**
  String get menuProfileUnavailable;

  /// No description provided for @menuCompanyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Company unavailable'**
  String get menuCompanyUnavailable;

  /// No description provided for @menuNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get menuNotifications;

  /// No description provided for @menuNotificationsHistory.
  ///
  /// In en, this message translates to:
  /// **'Read and unread notifications stay in this list.'**
  String get menuNotificationsHistory;

  /// No description provided for @menuNotificationsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No notifications'**
  String get menuNotificationsEmptyTitle;

  /// No description provided for @menuNotificationsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Listing updates, messages, and support replies will appear here.'**
  String get menuNotificationsEmptyMessage;

  /// No description provided for @menuNotificationFallback.
  ///
  /// In en, this message translates to:
  /// **'Notification'**
  String get menuNotificationFallback;

  /// No description provided for @menuMarkAllRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get menuMarkAllRead;

  /// No description provided for @noticeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get noticeDelete;

  /// No description provided for @noticeDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get noticeDeleteAll;

  /// No description provided for @noticeDeleteAllTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete all notifications?'**
  String get noticeDeleteAllTitle;

  /// No description provided for @noticeDeleteAllBody.
  ///
  /// In en, this message translates to:
  /// **'This removes them from your account.'**
  String get noticeDeleteAllBody;

  /// No description provided for @noticeDeleteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not delete the notification.'**
  String get noticeDeleteFailed;

  /// No description provided for @menuNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Notification Settings'**
  String get menuNotificationSettings;

  /// No description provided for @menuAllNotifications.
  ///
  /// In en, this message translates to:
  /// **'All notifications'**
  String get menuAllNotifications;

  /// No description provided for @menuAllNotificationsOn.
  ///
  /// In en, this message translates to:
  /// **'In-app alerts are on for every notification type.'**
  String get menuAllNotificationsOn;

  /// No description provided for @menuAllNotificationsOff.
  ///
  /// In en, this message translates to:
  /// **'In-app alerts are off for every notification type.'**
  String get menuAllNotificationsOff;

  /// No description provided for @menuCategoryAlerts.
  ///
  /// In en, this message translates to:
  /// **'Category alerts'**
  String get menuCategoryAlerts;

  /// No description provided for @menuCategoryAlertsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Separate alerts for each category are not available. Preferences are stored by notification type, and there is no category setting to save.'**
  String get menuCategoryAlertsUnavailable;

  /// No description provided for @menuWebQr.
  ///
  /// In en, this message translates to:
  /// **'Web QR code'**
  String get menuWebQr;

  /// No description provided for @menuWebQrMissingTitle.
  ///
  /// In en, this message translates to:
  /// **'No website address'**
  String get menuWebQrMissingTitle;

  /// No description provided for @menuWebQrMissingMessage.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR does not have a public website address configured, so there is no QR code to show.'**
  String get menuWebQrMissingMessage;

  /// No description provided for @menuSupport.
  ///
  /// In en, this message translates to:
  /// **'Technical support'**
  String get menuSupport;

  /// No description provided for @menuLiveSupport.
  ///
  /// In en, this message translates to:
  /// **'Live Support'**
  String get menuLiveSupport;

  /// No description provided for @liveSupportOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening live support…'**
  String get liveSupportOpening;

  /// No description provided for @liveSupportUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Live support is not available until an official support account is designated.'**
  String get liveSupportUnavailable;

  /// No description provided for @liveSupportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open live support. Try again.'**
  String get liveSupportFailed;

  /// No description provided for @liveSupportSendFailed.
  ///
  /// In en, this message translates to:
  /// **'The message could not be sent. It was not saved. Try again.'**
  String get liveSupportSendFailed;

  /// No description provided for @liveSupportMessageInvalid.
  ///
  /// In en, this message translates to:
  /// **'The message is empty or longer than allowed.'**
  String get liveSupportMessageInvalid;

  /// No description provided for @liveSupportResolved.
  ///
  /// In en, this message translates to:
  /// **'The issue is resolved. This conversation is closed and its history is kept.'**
  String get liveSupportResolved;

  /// No description provided for @liveSupportResolve.
  ///
  /// In en, this message translates to:
  /// **'تم حل المشكلة'**
  String get liveSupportResolve;

  /// No description provided for @liveSupportResolveTitle.
  ///
  /// In en, this message translates to:
  /// **'Close conversation'**
  String get liveSupportResolveTitle;

  /// No description provided for @liveSupportResolveBody.
  ///
  /// In en, this message translates to:
  /// **'Close this conversation after resolving the issue? The user will not be able to send new messages, and the history is kept.'**
  String get liveSupportResolveBody;

  /// No description provided for @liveSupportResolveFailed.
  ///
  /// In en, this message translates to:
  /// **'The conversation could not be closed.'**
  String get liveSupportResolveFailed;

  /// No description provided for @adminStartConversation.
  ///
  /// In en, this message translates to:
  /// **'Start Conversation'**
  String get adminStartConversation;

  /// No description provided for @menuSupportNew.
  ///
  /// In en, this message translates to:
  /// **'New ticket'**
  String get menuSupportNew;

  /// No description provided for @menuSupportSubject.
  ///
  /// In en, this message translates to:
  /// **'Subject'**
  String get menuSupportSubject;

  /// No description provided for @menuSupportMessage.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get menuSupportMessage;

  /// No description provided for @menuSupportSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get menuSupportSend;

  /// No description provided for @menuSupportSubjectInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a subject between 3 and 150 characters.'**
  String get menuSupportSubjectInvalid;

  /// No description provided for @menuSupportMessageInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a message between 1 and 5,000 characters.'**
  String get menuSupportMessageInvalid;

  /// No description provided for @menuSupportEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No support tickets'**
  String get menuSupportEmptyTitle;

  /// No description provided for @menuSupportEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Start a conversation with ALSOOR. An administrator\'s reply appears in the same thread.'**
  String get menuSupportEmptyMessage;

  /// No description provided for @menuSupportRefreshHint.
  ///
  /// In en, this message translates to:
  /// **'New messages appear here as they arrive.'**
  String get menuSupportRefreshHint;

  /// No description provided for @menuSupportClose.
  ///
  /// In en, this message translates to:
  /// **'Close ticket'**
  String get menuSupportClose;

  /// No description provided for @menuSupportReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen ticket'**
  String get menuSupportReopen;

  /// No description provided for @menuSupportYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get menuSupportYou;

  /// No description provided for @menuSupportStaff.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR support'**
  String get menuSupportStaff;

  /// No description provided for @menuSupportCustomer.
  ///
  /// In en, this message translates to:
  /// **'Customer'**
  String get menuSupportCustomer;

  /// No description provided for @menuSupportClosed.
  ///
  /// In en, this message translates to:
  /// **'This ticket is closed.'**
  String get menuSupportClosed;

  /// No description provided for @menuSupportStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get menuSupportStatusOpen;

  /// No description provided for @menuSupportStatusInProgress.
  ///
  /// In en, this message translates to:
  /// **'In Progress'**
  String get menuSupportStatusInProgress;

  /// No description provided for @menuSupportStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for you'**
  String get menuSupportStatusPending;

  /// No description provided for @menuSupportStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get menuSupportStatusResolved;

  /// No description provided for @menuSupportStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get menuSupportStatusClosed;

  /// No description provided for @supportCategoryHeading.
  ///
  /// In en, this message translates to:
  /// **'Issue type'**
  String get supportCategoryHeading;

  /// No description provided for @supportCategoryAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get supportCategoryAccount;

  /// No description provided for @supportCategoryListing.
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get supportCategoryListing;

  /// No description provided for @supportCategoryCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get supportCategoryCompany;

  /// No description provided for @supportCategoryChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get supportCategoryChat;

  /// No description provided for @supportCategoryJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs'**
  String get supportCategoryJobs;

  /// No description provided for @supportCategorySafety.
  ///
  /// In en, this message translates to:
  /// **'Safety'**
  String get supportCategorySafety;

  /// No description provided for @supportCategoryTechnical.
  ///
  /// In en, this message translates to:
  /// **'Technical'**
  String get supportCategoryTechnical;

  /// No description provided for @supportCategoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get supportCategoryOther;

  /// No description provided for @menuTerms.
  ///
  /// In en, this message translates to:
  /// **'Terms and conditions'**
  String get menuTerms;

  /// No description provided for @menuTermsBody.
  ///
  /// In en, this message translates to:
  /// **'These terms apply to your use of the ALSOOR app in GCC countries. They describe how accounts, listings, and messages work. They are not a company registration and they do not promise a particular legal result.\n\nAccount registration and eligibility. You need an account to publish, follow, message, or contact support. You provide a name, an email address, and a password. You must be able to form an agreement for the account you open. One person should not open an account for someone else without authority. You are responsible for activity under your account, including keeping the sign-in details private.\n\nUser responsibilities. Use the app lawfully. Do not interfere with other people, the service, or its security. Do not post content you do not have the right to share. Information you publish should be accurate to the best of your knowledge.\n\nFree listing rules and expiration. Publishing a listing does not charge a listing fee in the app. A published listing stays active until its owner removes it, marks it sold, or an authorized administrator moderates it. It does not expire because of its age. A listing that was removed, sold, or moderated is not shown as a public ad.\n\nHow many ads you can have. Active listings are not limited by account type. A company listing still requires an approved company. Drafts and listings that are no longer active stay on the account.\n\nProhibited and fraudulent listings. Do not list anything illegal, stolen, unsafe, or misleading. Do not impersonate another person or company. Do not use a listing to collect money or information under false pretences. Photos, video, and the description must relate to what is offered.\n\nModeration and suspension. ALSOOR may review listings and accounts. A listing can be hidden, and an account can be suspended or banned, when these terms are broken or when a report needs review. Moderation does not mean that every listing has been checked, and it does not mean that an unchecked listing is approved.\n\nBuyers and sellers. You deal with each other. Agree the item, the price, the place, and the payment between yourselves. Check what you are buying or selling before you complete a handover. ALSOOR is not a party to that handover.\n\nNo guarantee of transactions. ALSOOR does not guarantee that a listing is accurate, that a person will reply, that a meeting is safe, or that a sale will be completed. A conversation, a phone number, or a follow is not a promise to buy or sell.\n\nIntellectual property. The ALSOOR name, app design, and software belong to their owners. You keep the rights in the text, photos, and video you submit, and you allow ALSOOR to store and display them so the listing, profile, and messages can work. Do not upload content that infringes someone else\'s rights.\n\nSuspension and termination. You can stop using the app at any time. ALSOOR can suspend or close an account that breaks these terms, is used for fraud, or creates a security risk. Closing an account does not by itself undo a message or a listing that other people already received, except where the service deletes or hides it.\n\nDisputes and applicable laws. Try to resolve a disagreement with the other person first. Use Technical support inside the app when you need help with the service. These terms do not name a court, a registration authority, or a company number, because none is published in the app. The laws that apply are those of the place where you use the service, without ALSOOR claiming a specific forum.\n\nThese terms are shown in the app and may be updated. Continuing to use the app after an update means you are using the terms then shown.'**
  String get menuTermsBody;

  /// No description provided for @menuPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get menuPrivacy;

  /// No description provided for @menuPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'This policy describes the information ALSOOR stores so the app can work. It does not add a legal guarantee beyond what the service actually does. Privacy questions go to Technical support inside the app. No separate privacy email address is published here.\n\nAccount information. Registration stores your name, email address, and chosen language. The password is handled by the sign-in service and is not shown in the app. The account also stores the status needed to sign in, such as whether the account is active or restricted.\n\nListing images, videos, and locations. A listing stores the title, description, price, category, and country or city you choose. Photos and an optional video are stored so they can be shown on the listing. If you drop a map pin, the latitude and longitude are stored. If you do not set a pin, no map location is stored for that listing.\n\nMessages and attachments. Messages between users are stored with the conversation, including the text and the time they were sent. The service can also store image, video, document, and voice attachments on a message. Support tickets and the replies in them are stored with your account. Following someone is not required before a conversation.\n\nContact numbers and visibility. A phone number on a listing is stored when you enter it. It is shown to people viewing that listing only if you agree to publish it. Your private contact settings are not the same thing as that published number. You can turn chat off for your account; a person who is blocked cannot message you.\n\nStorage and security. Account, listing, message, and file data are stored by the sign-in and database service configured for the app. Access to private rows is limited by account rules: guests can read public active listings, and private items such as messages require the signed-in participant. No method of storage is perfectly secure, and this policy does not promise that unauthorised access can never happen.\n\nNotifications and device permissions. The app can ask for permission to use the photo library, camera, microphone, and location when you add a listing, and for notifications when you allow alerts. In-app and push alerts can be turned on or off together in Notification settings. A separate switch for each category is not stored. A new follower, a new message, and support replies can create a notification when alerts are on.\n\nRetention and deletion. Information is kept while the account and the related listing or conversation exist. You can ask Technical support in the app to request account deletion. When a deletion request is recorded, it is scheduled for 14 days and can be cancelled while it is still pending. A completed deletion removes the account; some records, such as the deletion request itself, may remain as an operational record. Messages and listings may remain visible to the other person until they are deleted or hidden by the service.\n\nYour privacy rights. You can see and update the profile details the app lets you edit, turn notifications off, unpublish a contact number on a listing you control, unfollow someone, and ask support about the information held for your account. ALSOOR does not publish a separate regulator or a postal address in this app, so those requests are handled through Technical support.\n\nThird-party services. Sign-in, database storage, and file storage are provided by the service configured for the app. Maps directions open in the maps application you choose. Calls and WhatsApp open in those apps when you tap them, using a number the seller published. Those services have their own policies. ALSOOR does not sell your information as a product of this app.\n\nSupport and privacy inquiries. Use Technical support in the sidebar. Describe the request in the ticket. A reply appears in the same thread. Do not send passwords or full payment card numbers in a message.\n\nAccount deletion. The sidebar can delete the signed-in account after the password is confirmed again. Deleting the account removes the sign-in record and the profile. Personal listings, follows, favorites, notifications, blocks, and support tickets stored on that account are removed with the profile. A listing filed for a company moves to that company\'s owner. Messages already sent remain in the other person\'s conversation, and the sender reference is cleared. The buyer or seller reference on a conversation is cleared. An account that owns a company is not deleted while that company still exists. The administrator account is not deleted.'**
  String get menuPrivacyBody;

  /// No description provided for @menuFavoritesEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No favorites yet'**
  String get menuFavoritesEmptyTitle;

  /// No description provided for @menuFavoritesEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Ads you save will appear here.'**
  String get menuFavoritesEmptyMessage;

  /// No description provided for @menuFavoriteUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This ad is no longer available.'**
  String get menuFavoriteUnavailable;

  /// No description provided for @menuMyAdsEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No ads yet'**
  String get menuMyAdsEmptyTitle;

  /// No description provided for @menuMyAdsEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Ads you publish will appear here, including drafts.'**
  String get menuMyAdsEmptyMessage;

  /// No description provided for @menuStatusDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get menuStatusDraft;

  /// No description provided for @menuStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get menuStatusActive;

  /// No description provided for @menuStatusReserved.
  ///
  /// In en, this message translates to:
  /// **'Reserved'**
  String get menuStatusReserved;

  /// No description provided for @menuStatusSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get menuStatusSold;

  /// No description provided for @menuStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get menuStatusExpired;

  /// No description provided for @menuStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get menuStatusSuspended;

  /// No description provided for @menuStatusRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed'**
  String get menuStatusRemoved;

  /// No description provided for @menuAuthFavorites.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your favorites.'**
  String get menuAuthFavorites;

  /// No description provided for @menuAuthMyAds.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your ads.'**
  String get menuAuthMyAds;

  /// No description provided for @menuAuthFollows.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see followers and following.'**
  String get menuAuthFollows;

  /// No description provided for @menuAuthNotifications.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your notifications.'**
  String get menuAuthNotifications;

  /// No description provided for @menuAuthNotificationSettings.
  ///
  /// In en, this message translates to:
  /// **'Sign in to change notification settings.'**
  String get menuAuthNotificationSettings;

  /// No description provided for @menuAuthSupport.
  ///
  /// In en, this message translates to:
  /// **'Sign in to contact support.'**
  String get menuAuthSupport;

  /// No description provided for @menuCouldNotLoad.
  ///
  /// In en, this message translates to:
  /// **'Could not load'**
  String get menuCouldNotLoad;

  /// No description provided for @menuAccountNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This account feature is unavailable because Supabase is not configured.'**
  String get menuAccountNotConfigured;

  /// No description provided for @menuAccountNotSignedIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use this feature.'**
  String get menuAccountNotSignedIn;

  /// No description provided for @menuAccountInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the details and try again.'**
  String get menuAccountInvalid;

  /// No description provided for @menuAccountRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Try again later.'**
  String get menuAccountRateLimited;

  /// No description provided for @menuAccountClosed.
  ///
  /// In en, this message translates to:
  /// **'This ticket is closed.'**
  String get menuAccountClosed;

  /// No description provided for @menuAccountNotFound.
  ///
  /// In en, this message translates to:
  /// **'This could not be found.'**
  String get menuAccountNotFound;

  /// No description provided for @menuAccountNetwork.
  ///
  /// In en, this message translates to:
  /// **'Could not reach ALSOOR. Check your connection and try again.'**
  String get menuAccountNetwork;

  /// No description provided for @menuAccountUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get menuAccountUnknown;

  /// No description provided for @addAdPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get addAdPhoneLabel;

  /// No description provided for @addAdPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'National number'**
  String get addAdPhoneHint;

  /// No description provided for @addAdPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid mobile number for the selected country.'**
  String get addAdPhoneInvalid;

  /// No description provided for @addAdPhoneConsent.
  ///
  /// In en, this message translates to:
  /// **'I agree to publish this number on the ad.'**
  String get addAdPhoneConsent;

  /// No description provided for @addAdPhoneConsentError.
  ///
  /// In en, this message translates to:
  /// **'Agree to publish the mobile number before posting.'**
  String get addAdPhoneConsentError;

  /// No description provided for @addAdContactRequired.
  ///
  /// In en, this message translates to:
  /// **'Add a valid mobile number and agree to publish it.'**
  String get addAdContactRequired;

  /// No description provided for @addAdDialKw.
  ///
  /// In en, this message translates to:
  /// **'Kuwait (+965)'**
  String get addAdDialKw;

  /// No description provided for @addAdDialSa.
  ///
  /// In en, this message translates to:
  /// **'Saudi Arabia (+966)'**
  String get addAdDialSa;

  /// No description provided for @addAdDialAe.
  ///
  /// In en, this message translates to:
  /// **'United Arab Emirates (+971)'**
  String get addAdDialAe;

  /// No description provided for @addAdDialQa.
  ///
  /// In en, this message translates to:
  /// **'Qatar (+974)'**
  String get addAdDialQa;

  /// No description provided for @addAdDialBh.
  ///
  /// In en, this message translates to:
  /// **'Bahrain (+973)'**
  String get addAdDialBh;

  /// No description provided for @addAdDialOm.
  ///
  /// In en, this message translates to:
  /// **'Oman (+968)'**
  String get addAdDialOm;

  /// No description provided for @listingSeller.
  ///
  /// In en, this message translates to:
  /// **'Seller'**
  String get listingSeller;

  /// No description provided for @listingSpecsTitle.
  ///
  /// In en, this message translates to:
  /// **'Specifications'**
  String get listingSpecsTitle;

  /// No description provided for @listingSpecsOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get listingSpecsOverview;

  /// No description provided for @listingSpecsDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get listingSpecsDetails;

  /// No description provided for @listingViewSeller.
  ///
  /// In en, this message translates to:
  /// **'View seller profile'**
  String get listingViewSeller;

  /// No description provided for @listingCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get listingCall;

  /// No description provided for @listingWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get listingWhatsApp;

  /// No description provided for @listingShare.
  ///
  /// In en, this message translates to:
  /// **'Share Listing'**
  String get listingShare;

  /// No description provided for @listingCopyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy Link'**
  String get listingCopyLink;

  /// No description provided for @listingLinkCopied.
  ///
  /// In en, this message translates to:
  /// **'Link copied'**
  String get listingLinkCopied;

  /// No description provided for @listingChat.
  ///
  /// In en, this message translates to:
  /// **'Chat'**
  String get listingChat;

  /// No description provided for @listingChatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This seller is not accepting chat.'**
  String get listingChatUnavailable;

  /// No description provided for @listingChatFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not start the chat. Try again.'**
  String get listingChatFailed;

  /// No description provided for @listingContactFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this contact method.'**
  String get listingContactFailed;

  /// No description provided for @listingVideoLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading video…'**
  String get listingVideoLoading;

  /// No description provided for @listingVideoRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get listingVideoRetry;

  /// No description provided for @listingMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get listingMute;

  /// No description provided for @listingUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get listingUnmute;

  /// No description provided for @listingFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get listingFullscreen;

  /// No description provided for @listingClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get listingClose;

  /// No description provided for @myAdsUpdatePhone.
  ///
  /// In en, this message translates to:
  /// **'Update number'**
  String get myAdsUpdatePhone;

  /// No description provided for @myAdsPhoneSaved.
  ///
  /// In en, this message translates to:
  /// **'Contact number updated.'**
  String get myAdsPhoneSaved;

  /// No description provided for @myAdsPhoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact number'**
  String get myAdsPhoneTitle;

  /// No description provided for @listingMediaCount.
  ///
  /// In en, this message translates to:
  /// **'{current}/{total}'**
  String listingMediaCount(int current, int total);

  /// No description provided for @listingDirections.
  ///
  /// In en, this message translates to:
  /// **'Directions'**
  String get listingDirections;

  /// No description provided for @listingDirectionsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google Maps.'**
  String get listingDirectionsFailed;

  /// No description provided for @addAdCoreLocked.
  ///
  /// In en, this message translates to:
  /// **'Category and country can only change before the ad is published.'**
  String get addAdCoreLocked;

  /// No description provided for @myAdsSectionActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get myAdsSectionActive;

  /// No description provided for @myAdsSectionExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get myAdsSectionExpired;

  /// No description provided for @myAdsSectionDrafts.
  ///
  /// In en, this message translates to:
  /// **'Drafts'**
  String get myAdsSectionDrafts;

  /// No description provided for @myAdsSectionOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get myAdsSectionOther;

  /// No description provided for @myAdsEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get myAdsEdit;

  /// No description provided for @myAdsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete Advertisement'**
  String get myAdsDelete;

  /// No description provided for @myAdsRepublish.
  ///
  /// In en, this message translates to:
  /// **'Republish'**
  String get myAdsRepublish;

  /// No description provided for @myAdsPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish'**
  String get myAdsPublish;

  /// No description provided for @myAdsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this advertisement?'**
  String get myAdsDeleteTitle;

  /// No description provided for @myAdsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This removes the ad from ALSOOR. This cannot be undone.'**
  String get myAdsDeleteBody;

  /// No description provided for @myAdsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get myAdsDeleteConfirm;

  /// No description provided for @myAdsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get myAdsCancel;

  /// No description provided for @myAdsRepublished.
  ///
  /// In en, this message translates to:
  /// **'Your ad is published again.'**
  String get myAdsRepublished;

  /// No description provided for @myAdsDeleted.
  ///
  /// In en, this message translates to:
  /// **'The ad was deleted.'**
  String get myAdsDeleted;

  /// No description provided for @myAdsSaved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved successfully'**
  String get myAdsSaved;

  /// No description provided for @myAdsNotRenewable.
  ///
  /// In en, this message translates to:
  /// **'This ad cannot be republished.'**
  String get myAdsNotRenewable;

  /// No description provided for @myAdsMediaInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the photos and video, then try again.'**
  String get myAdsMediaInvalid;

  /// No description provided for @myAdsCategoryLocked.
  ///
  /// In en, this message translates to:
  /// **'Category and country stay as they were published. You can still change the city.'**
  String get myAdsCategoryLocked;

  /// No description provided for @editAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Edit ad'**
  String get editAdTitle;

  /// No description provided for @editAdSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get editAdSave;

  /// No description provided for @editAdSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get editAdSaving;

  /// No description provided for @editAdPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get editAdPhotos;

  /// No description provided for @editAdAddPhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get editAdAddPhoto;

  /// No description provided for @editAdVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get editAdVideo;

  /// No description provided for @editAdAddVideo.
  ///
  /// In en, this message translates to:
  /// **'Add video'**
  String get editAdAddVideo;

  /// No description provided for @editAdRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get editAdRemove;

  /// No description provided for @editAdMoveBack.
  ///
  /// In en, this message translates to:
  /// **'Move back'**
  String get editAdMoveBack;

  /// No description provided for @editAdMoveForward.
  ///
  /// In en, this message translates to:
  /// **'Move forward'**
  String get editAdMoveForward;

  /// No description provided for @notifyGroupsTitle.
  ///
  /// In en, this message translates to:
  /// **'Notification types'**
  String get notifyGroupsTitle;

  /// No description provided for @notifyGroupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'In-app alerts for this group.'**
  String get notifyGroupSubtitle;

  /// No description provided for @notifyGroupMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get notifyGroupMessages;

  /// No description provided for @notifyGroupReactions.
  ///
  /// In en, this message translates to:
  /// **'Listing reactions'**
  String get notifyGroupReactions;

  /// No description provided for @notifyGroupSupport.
  ///
  /// In en, this message translates to:
  /// **'Support'**
  String get notifyGroupSupport;

  /// No description provided for @notifyGroupFollows.
  ///
  /// In en, this message translates to:
  /// **'Follows'**
  String get notifyGroupFollows;

  /// No description provided for @notifyGroupListings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get notifyGroupListings;

  /// No description provided for @notifyGroupFindIt.
  ///
  /// In en, this message translates to:
  /// **'Find It For Me'**
  String get notifyGroupFindIt;

  /// No description provided for @notifyGroupAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get notifyGroupAccount;

  /// No description provided for @pushNotConfigured.
  ///
  /// In en, this message translates to:
  /// **'This build has no Firebase project, so push alerts cannot be delivered. In-app notifications still arrive. Push starts after Firebase is configured with FIREBASE_API_KEY, FIREBASE_APP_ID, FIREBASE_MESSAGING_SENDER_ID, and FIREBASE_PROJECT_ID.'**
  String get pushNotConfigured;

  /// No description provided for @browseCountryTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your country'**
  String get browseCountryTitle;

  /// No description provided for @browseCountryMessage.
  ///
  /// In en, this message translates to:
  /// **'Location is unavailable or outside the GCC. Choose a country to see its listings. You can change this in Settings.'**
  String get browseCountryMessage;

  /// No description provided for @browseCountryOutside.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR currently supports Kuwait, Saudi Arabia, the UAE, Qatar, Bahrain, and Oman. Choose a supported country to see its listings.'**
  String get browseCountryOutside;

  /// No description provided for @browseCountryPermission.
  ///
  /// In en, this message translates to:
  /// **'Location permission is off or unavailable, so ALSOOR cannot detect your country. Choose a supported country to continue. You can allow location in Settings.'**
  String get browseCountryPermission;

  /// No description provided for @browseCountryOpenSettings.
  ///
  /// In en, this message translates to:
  /// **'Open Settings'**
  String get browseCountryOpenSettings;

  /// No description provided for @browseCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get browseCountryLabel;

  /// No description provided for @accountCountryMessage.
  ///
  /// In en, this message translates to:
  /// **'Choose the GCC country for your account. You can change it later in Settings.'**
  String get accountCountryMessage;

  /// No description provided for @settingsSectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get settingsSectionAccount;

  /// No description provided for @settingsSectionNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get settingsSectionNotifications;

  /// No description provided for @settingsSectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get settingsSectionPreferences;

  /// No description provided for @settingsWhatsapp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get settingsWhatsapp;

  /// No description provided for @settingsContactUs.
  ///
  /// In en, this message translates to:
  /// **'Contact us'**
  String get settingsContactUs;

  /// No description provided for @settingsWhatsappFailed.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp could not be opened.'**
  String get settingsWhatsappFailed;

  /// No description provided for @settingsTiktokFailed.
  ///
  /// In en, this message translates to:
  /// **'TikTok could not be opened.'**
  String get settingsTiktokFailed;

  /// No description provided for @adminDashboard.
  ///
  /// In en, this message translates to:
  /// **'Admin Dashboard'**
  String get adminDashboard;

  /// No description provided for @adminDenied.
  ///
  /// In en, this message translates to:
  /// **'This account is not an administrator.'**
  String get adminDenied;

  /// No description provided for @adminStats.
  ///
  /// In en, this message translates to:
  /// **'Statistics'**
  String get adminStats;

  /// No description provided for @adminUsers.
  ///
  /// In en, this message translates to:
  /// **'Users'**
  String get adminUsers;

  /// No description provided for @adminListings.
  ///
  /// In en, this message translates to:
  /// **'Listings'**
  String get adminListings;

  /// No description provided for @adminCategories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get adminCategories;

  /// No description provided for @adminCompanies.
  ///
  /// In en, this message translates to:
  /// **'Companies'**
  String get adminCompanies;

  /// No description provided for @adminDocuments.
  ///
  /// In en, this message translates to:
  /// **'Company Documents'**
  String get adminDocuments;

  /// No description provided for @adminLicenses.
  ///
  /// In en, this message translates to:
  /// **'Company Licenses'**
  String get adminLicenses;

  /// No description provided for @adminJobs.
  ///
  /// In en, this message translates to:
  /// **'Jobs and applications'**
  String get adminJobs;

  /// No description provided for @adminReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get adminReports;

  /// No description provided for @adminAppeals.
  ///
  /// In en, this message translates to:
  /// **'Appeals'**
  String get adminAppeals;

  /// No description provided for @adminCases.
  ///
  /// In en, this message translates to:
  /// **'Activity Requiring Review'**
  String get adminCases;

  /// No description provided for @adminFraud.
  ///
  /// In en, this message translates to:
  /// **'Suspicious activity'**
  String get adminFraud;

  /// No description provided for @adminBanners.
  ///
  /// In en, this message translates to:
  /// **'Advertising Slider'**
  String get adminBanners;

  /// No description provided for @adminAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'General Notifications'**
  String get adminAnnouncements;

  /// No description provided for @adminAudienceAll.
  ///
  /// In en, this message translates to:
  /// **'Everyone'**
  String get adminAudienceAll;

  /// No description provided for @adminSettings.
  ///
  /// In en, this message translates to:
  /// **'Business rules'**
  String get adminSettings;

  /// No description provided for @adminAudit.
  ///
  /// In en, this message translates to:
  /// **'Review History'**
  String get adminAudit;

  /// No description provided for @adminSearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get adminSearch;

  /// No description provided for @adminSearchByUserNumber.
  ///
  /// In en, this message translates to:
  /// **'Search by user number'**
  String get adminSearchByUserNumber;

  /// No description provided for @adminUserNotFound.
  ///
  /// In en, this message translates to:
  /// **'No matching user was found.'**
  String get adminUserNotFound;

  /// No description provided for @adminVerifyAccount.
  ///
  /// In en, this message translates to:
  /// **'Verify account'**
  String get adminVerifyAccount;

  /// No description provided for @adminVerifyAccountConfirm.
  ///
  /// In en, this message translates to:
  /// **'Verify {name}, user number {number}?'**
  String adminVerifyAccountConfirm(String name, int number);

  /// No description provided for @adminAccountVerified.
  ///
  /// In en, this message translates to:
  /// **'This account is verified.'**
  String get adminAccountVerified;

  /// No description provided for @adminUserListingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'This account has no listings.'**
  String get adminUserListingsEmpty;

  /// No description provided for @adminAccountCreated.
  ///
  /// In en, this message translates to:
  /// **'Account created'**
  String get adminAccountCreated;

  /// No description provided for @adminReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get adminReason;

  /// No description provided for @adminSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get adminSuspend;

  /// No description provided for @adminReactivate.
  ///
  /// In en, this message translates to:
  /// **'Reactivate'**
  String get adminReactivate;

  /// No description provided for @adminHide.
  ///
  /// In en, this message translates to:
  /// **'Hide'**
  String get adminHide;

  /// No description provided for @adminRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get adminRestore;

  /// No description provided for @adminRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get adminRemove;

  /// No description provided for @adminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get adminApprove;

  /// No description provided for @adminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get adminReject;

  /// No description provided for @adminVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get adminVerify;

  /// No description provided for @adminStaff.
  ///
  /// In en, this message translates to:
  /// **'Staff'**
  String get adminStaff;

  /// No description provided for @adminResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get adminResolved;

  /// No description provided for @adminInProgress.
  ///
  /// In en, this message translates to:
  /// **'In progress'**
  String get adminInProgress;

  /// No description provided for @adminClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get adminClosed;

  /// No description provided for @adminTitleEn.
  ///
  /// In en, this message translates to:
  /// **'English title'**
  String get adminTitleEn;

  /// No description provided for @adminTitleAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic title'**
  String get adminTitleAr;

  /// No description provided for @adminBodyEn.
  ///
  /// In en, this message translates to:
  /// **'English message'**
  String get adminBodyEn;

  /// No description provided for @adminBodyAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic message'**
  String get adminBodyAr;

  /// No description provided for @homeThemeToggle.
  ///
  /// In en, this message translates to:
  /// **'Light or dark'**
  String get homeThemeToggle;

  /// No description provided for @smartMin.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get smartMin;

  /// No description provided for @smartMax.
  ///
  /// In en, this message translates to:
  /// **'Up to'**
  String get smartMax;

  /// No description provided for @smartYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get smartYear;

  /// No description provided for @saveSearch.
  ///
  /// In en, this message translates to:
  /// **'Save search'**
  String get saveSearch;

  /// No description provided for @searchSaved.
  ///
  /// In en, this message translates to:
  /// **'Search saved. New matching listings appear in your notifications.'**
  String get searchSaved;

  /// No description provided for @mapSearch.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapSearch;

  /// No description provided for @mapAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get mapAny;

  /// No description provided for @mapKm.
  ///
  /// In en, this message translates to:
  /// **'km'**
  String get mapKm;

  /// No description provided for @mapNearMe.
  ///
  /// In en, this message translates to:
  /// **'Near me'**
  String get mapNearMe;

  /// No description provided for @mapEmpty.
  ///
  /// In en, this message translates to:
  /// **'No listings with a public pin match these filters.'**
  String get mapEmpty;

  /// No description provided for @nearby.
  ///
  /// In en, this message translates to:
  /// **'Nearby'**
  String get nearby;

  /// No description provided for @nearbyDenied.
  ///
  /// In en, this message translates to:
  /// **'Allow location access to filter listings by distance.'**
  String get nearbyDenied;

  /// No description provided for @nearbyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Location is unavailable on this device.'**
  String get nearbyUnavailable;

  /// No description provided for @nearbyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No listings with a saved location are inside this distance.'**
  String get nearbyEmpty;

  /// No description provided for @nearbyAll.
  ///
  /// In en, this message translates to:
  /// **'All categories'**
  String get nearbyAll;

  /// No description provided for @nearbySearch.
  ///
  /// In en, this message translates to:
  /// **'Search titles or keywords'**
  String get nearbySearch;

  /// No description provided for @nearbyMyLocation.
  ///
  /// In en, this message translates to:
  /// **'My Location'**
  String get nearbyMyLocation;

  /// No description provided for @nearbyPlace.
  ///
  /// In en, this message translates to:
  /// **'Long-press the map to choose where to search.'**
  String get nearbyPlace;

  /// No description provided for @nearbyOpen.
  ///
  /// In en, this message translates to:
  /// **'Open listing'**
  String get nearbyOpen;

  /// No description provided for @videoFeed.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get videoFeed;

  /// No description provided for @videoEmpty.
  ///
  /// In en, this message translates to:
  /// **'No listing videos yet.'**
  String get videoEmpty;

  /// No description provided for @videoDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get videoDetails;

  /// No description provided for @videoPlay.
  ///
  /// In en, this message translates to:
  /// **'Play or pause'**
  String get videoPlay;

  /// No description provided for @videoMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get videoMute;

  /// No description provided for @priceHistory.
  ///
  /// In en, this message translates to:
  /// **'Price history'**
  String get priceHistory;

  /// No description provided for @priceReduced.
  ///
  /// In en, this message translates to:
  /// **'Reduced'**
  String get priceReduced;

  /// No description provided for @priceRaised.
  ///
  /// In en, this message translates to:
  /// **'Raised'**
  String get priceRaised;

  /// No description provided for @verifiedBadge.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verifiedBadge;

  /// No description provided for @compareAdd.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compareAdd;

  /// No description provided for @compareRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove from compare'**
  String get compareRemove;

  /// No description provided for @compareOpen.
  ///
  /// In en, this message translates to:
  /// **'Open comparison'**
  String get compareOpen;

  /// No description provided for @compareFull.
  ///
  /// In en, this message translates to:
  /// **'Compare up to 3 listings.'**
  String get compareFull;

  /// No description provided for @compareCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose listings from the same category.'**
  String get compareCategory;

  /// No description provided for @compareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare'**
  String get compareTitle;

  /// No description provided for @compareEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add 2 or 3 listings from the same category.'**
  String get compareEmpty;

  /// No description provided for @comparePrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get comparePrice;

  /// No description provided for @compareCity.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get compareCity;

  /// No description provided for @compareCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get compareCondition;

  /// No description provided for @analyticsViews.
  ///
  /// In en, this message translates to:
  /// **'Views'**
  String get analyticsViews;

  /// No description provided for @analyticsContacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get analyticsContacts;

  /// No description provided for @analyticsFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get analyticsFavorites;

  /// No description provided for @analyticsShares.
  ///
  /// In en, this message translates to:
  /// **'Shares'**
  String get analyticsShares;

  /// No description provided for @analyticsWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get analyticsWeek;

  /// No description provided for @analyticsMonth.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get analyticsMonth;

  /// No description provided for @adminUnverify.
  ///
  /// In en, this message translates to:
  /// **'Remove verification'**
  String get adminUnverify;

  /// No description provided for @adminVerifiedNow.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get adminVerifiedNow;

  /// No description provided for @adminVerificationDenied.
  ///
  /// In en, this message translates to:
  /// **'Only an administrator can change verification.'**
  String get adminVerificationDenied;

  /// No description provided for @adminVerificationIneligible.
  ///
  /// In en, this message translates to:
  /// **'This account cannot be verified while it is inactive.'**
  String get adminVerificationIneligible;

  /// No description provided for @accountIndividual.
  ///
  /// In en, this message translates to:
  /// **'Individual'**
  String get accountIndividual;

  /// No description provided for @accountCompany.
  ///
  /// In en, this message translates to:
  /// **'Company'**
  String get accountCompany;

  /// No description provided for @companySetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Company account'**
  String get companySetupTitle;

  /// No description provided for @companyPending.
  ///
  /// In en, this message translates to:
  /// **'An administrator reviews the company before it can publish.'**
  String get companyPending;

  /// No description provided for @companyTradeName.
  ///
  /// In en, this message translates to:
  /// **'Trade name'**
  String get companyTradeName;

  /// No description provided for @companyDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get companyDescription;

  /// No description provided for @companyCountry.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get companyCountry;

  /// No description provided for @companyCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get companyCategory;

  /// No description provided for @companyLicense.
  ///
  /// In en, this message translates to:
  /// **'Commercial License Number'**
  String get companyLicense;

  /// No description provided for @companyLicensePublicNotice.
  ///
  /// In en, this message translates to:
  /// **'The commercial license number will be public on the company profile.'**
  String get companyLicensePublicNotice;

  /// No description provided for @companyAuthority.
  ///
  /// In en, this message translates to:
  /// **'Issuing authority'**
  String get companyAuthority;

  /// No description provided for @companyPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get companyPhone;

  /// No description provided for @companyEmail.
  ///
  /// In en, this message translates to:
  /// **'Contact email'**
  String get companyEmail;

  /// No description provided for @companyNameRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the company name.'**
  String get companyNameRequired;

  /// No description provided for @companyLicenseRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter the license or registration number.'**
  String get companyLicenseRequired;

  /// No description provided for @companyCountryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a country.'**
  String get companyCountryRequired;

  /// No description provided for @companyPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a phone number with the country code, such as +96550000000.'**
  String get companyPhoneInvalid;

  /// No description provided for @companyEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get companyEmailInvalid;

  /// No description provided for @companyExpiry.
  ///
  /// In en, this message translates to:
  /// **'License expiry'**
  String get companyExpiry;

  /// No description provided for @companyDocument.
  ///
  /// In en, this message translates to:
  /// **'License photo'**
  String get companyDocument;

  /// No description provided for @adminServices.
  ///
  /// In en, this message translates to:
  /// **'Service prices'**
  String get adminServices;

  /// No description provided for @adminEnable.
  ///
  /// In en, this message translates to:
  /// **'Enable'**
  String get adminEnable;

  /// No description provided for @adminDisable.
  ///
  /// In en, this message translates to:
  /// **'Disable'**
  String get adminDisable;

  /// No description provided for @adminPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get adminPrice;

  /// No description provided for @serviceFree.
  ///
  /// In en, this message translates to:
  /// **'Free during the current launch.'**
  String get serviceFree;

  /// No description provided for @servicePrice.
  ///
  /// In en, this message translates to:
  /// **'Price before payment: {price} {currency}. Payment is not collected in the app.'**
  String servicePrice(String price, String currency);

  /// No description provided for @onboardingSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get onboardingSkip;

  /// No description provided for @onboardingBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get onboardingBack;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStart.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get onboardingStart;

  /// No description provided for @onboardingBrowseTitle.
  ///
  /// In en, this message translates to:
  /// **'Browse every category'**
  String get onboardingBrowseTitle;

  /// No description provided for @onboardingBrowseBody.
  ///
  /// In en, this message translates to:
  /// **'Look through listings across vehicles, real estate, electronics, services, and every other category.'**
  String get onboardingBrowseBody;

  /// No description provided for @onboardingSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search and discover'**
  String get onboardingSearchTitle;

  /// No description provided for @onboardingSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Find products and services with a search that covers the whole marketplace.'**
  String get onboardingSearchBody;

  /// No description provided for @onboardingPublishTitle.
  ///
  /// In en, this message translates to:
  /// **'Publish a listing easily'**
  String get onboardingPublishTitle;

  /// No description provided for @onboardingPublishBody.
  ///
  /// In en, this message translates to:
  /// **'Add the details, photos, and price, then publish your listing in a few steps.'**
  String get onboardingPublishBody;

  /// No description provided for @onboardingContactTitle.
  ///
  /// In en, this message translates to:
  /// **'Contact the seller'**
  String get onboardingContactTitle;

  /// No description provided for @onboardingContactBody.
  ///
  /// In en, this message translates to:
  /// **'Reach sellers through chat, WhatsApp, or a phone call.'**
  String get onboardingContactBody;

  /// No description provided for @recentlyViewed.
  ///
  /// In en, this message translates to:
  /// **'Recently viewed'**
  String get recentlyViewed;

  /// No description provided for @recentlyViewedEmpty.
  ///
  /// In en, this message translates to:
  /// **'Listings you open will appear here.'**
  String get recentlyViewedEmpty;

  /// No description provided for @recentlyViewedClear.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get recentlyViewedClear;

  /// No description provided for @recentlyViewedRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get recentlyViewedRemove;

  /// No description provided for @instagram.
  ///
  /// In en, this message translates to:
  /// **'Follow us on Instagram'**
  String get instagram;

  /// No description provided for @tiktokFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow us on TikTok'**
  String get tiktokFollow;

  /// No description provided for @advertisingSpace.
  ///
  /// In en, this message translates to:
  /// **'Want to advertise here?'**
  String get advertisingSpace;

  /// No description provided for @advertisingPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Your banner can appear here.'**
  String get advertisingPlaceholder;

  /// No description provided for @advertisingContactLead.
  ///
  /// In en, this message translates to:
  /// **'Want to advertise here? '**
  String get advertisingContactLead;

  /// No description provided for @advertisingContactAction.
  ///
  /// In en, this message translates to:
  /// **'Contact Administration'**
  String get advertisingContactAction;

  /// No description provided for @advertisingContactTail.
  ///
  /// In en, this message translates to:
  /// **'.'**
  String get advertisingContactTail;

  /// No description provided for @menuContactAdministration.
  ///
  /// In en, this message translates to:
  /// **'Contact Administration'**
  String get menuContactAdministration;

  /// No description provided for @carouselAdvertisingTitle.
  ///
  /// In en, this message translates to:
  /// **'Carousel Advertising'**
  String get carouselAdvertisingTitle;

  /// No description provided for @carouselAdvertisingAuth.
  ///
  /// In en, this message translates to:
  /// **'Sign in to contact administration about carousel advertising.'**
  String get carouselAdvertisingAuth;

  /// No description provided for @carouselAdvertisingNew.
  ///
  /// In en, this message translates to:
  /// **'New inquiry'**
  String get carouselAdvertisingNew;

  /// No description provided for @carouselAdvertisingSubject.
  ///
  /// In en, this message translates to:
  /// **'Carousel advertising'**
  String get carouselAdvertisingSubject;

  /// No description provided for @carouselAdvertisingEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No advertising inquiries'**
  String get carouselAdvertisingEmptyTitle;

  /// No description provided for @carouselAdvertisingEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Send a message and administration will reply in this conversation.'**
  String get carouselAdvertisingEmptyMessage;

  /// No description provided for @adminAdvertisingInquiries.
  ///
  /// In en, this message translates to:
  /// **'Advertising Inquiries'**
  String get adminAdvertisingInquiries;

  /// No description provided for @supportCategoryAdvertising.
  ///
  /// In en, this message translates to:
  /// **'Advertising'**
  String get supportCategoryAdvertising;

  /// No description provided for @replayTutorial.
  ///
  /// In en, this message translates to:
  /// **'Search Tutorial'**
  String get replayTutorial;

  /// No description provided for @tourFinish.
  ///
  /// In en, this message translates to:
  /// **'Finish'**
  String get tourFinish;

  /// No description provided for @tourBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get tourBack;

  /// No description provided for @tourNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tourNext;

  /// No description provided for @tourSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get tourSkip;

  /// No description provided for @tourFindSearchTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tourFindSearchTitle;

  /// No description provided for @tourFindSearchBody.
  ///
  /// In en, this message translates to:
  /// **'Tap Search to find the listings you\'re looking for.'**
  String get tourFindSearchBody;

  /// No description provided for @tourQueryTitle.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get tourQueryTitle;

  /// No description provided for @tourQueryBody.
  ///
  /// In en, this message translates to:
  /// **'Enter a listing or product name to see matching results.'**
  String get tourQueryBody;

  /// No description provided for @tourFiltersTitle.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get tourFiltersTitle;

  /// No description provided for @tourFiltersBody.
  ///
  /// In en, this message translates to:
  /// **'Use filters to narrow results by price, category, and location.'**
  String get tourFiltersBody;

  /// No description provided for @tourOpenListingTitle.
  ///
  /// In en, this message translates to:
  /// **'Listing'**
  String get tourOpenListingTitle;

  /// No description provided for @tourOpenListingBody.
  ///
  /// In en, this message translates to:
  /// **'Tap a listing to view its photos, price, description, and seller information.'**
  String get tourOpenListingBody;

  /// No description provided for @filterSearch.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filterSearch;

  /// No description provided for @filterShowResults.
  ///
  /// In en, this message translates to:
  /// **'Show Results'**
  String get filterShowResults;

  /// No description provided for @filterClear.
  ///
  /// In en, this message translates to:
  /// **'Clear Filters'**
  String get filterClear;

  /// No description provided for @filterMinPrice.
  ///
  /// In en, this message translates to:
  /// **'Min Price'**
  String get filterMinPrice;

  /// No description provided for @filterMaxPrice.
  ///
  /// In en, this message translates to:
  /// **'Max Price'**
  String get filterMaxPrice;

  /// No description provided for @filterPriceInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid price.'**
  String get filterPriceInvalid;

  /// No description provided for @filterPriceNegative.
  ///
  /// In en, this message translates to:
  /// **'Price cannot be negative.'**
  String get filterPriceNegative;

  /// No description provided for @filterPriceReversed.
  ///
  /// In en, this message translates to:
  /// **'Minimum price cannot exceed the maximum.'**
  String get filterPriceReversed;

  /// No description provided for @filterCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get filterCategory;

  /// No description provided for @filterSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get filterSubcategory;

  /// No description provided for @filterCity.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get filterCity;

  /// No description provided for @filterArea.
  ///
  /// In en, this message translates to:
  /// **'Area'**
  String get filterArea;

  /// No description provided for @filterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get filterAny;

  /// No description provided for @filterCurrency.
  ///
  /// In en, this message translates to:
  /// **'KWD'**
  String get filterCurrency;

  /// No description provided for @filterNoResults.
  ///
  /// In en, this message translates to:
  /// **'No listings match these filters.'**
  String get filterNoResults;

  /// No description provided for @websiteQrSave.
  ///
  /// In en, this message translates to:
  /// **'Save QR code'**
  String get websiteQrSave;

  /// No description provided for @websiteQrShare.
  ///
  /// In en, this message translates to:
  /// **'Share QR code'**
  String get websiteQrShare;

  /// No description provided for @adminBannerTitle.
  ///
  /// In en, this message translates to:
  /// **'Banner title'**
  String get adminBannerTitle;

  /// No description provided for @adminBannerLink.
  ///
  /// In en, this message translates to:
  /// **'Destination link'**
  String get adminBannerLink;

  /// No description provided for @adminBannerOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get adminBannerOrder;

  /// No description provided for @adminBannerImage.
  ///
  /// In en, this message translates to:
  /// **'Banner image'**
  String get adminBannerImage;

  /// No description provided for @adminBannerSize.
  ///
  /// In en, this message translates to:
  /// **'Use a 1200 × 400 px image (standard) or 2400 × 800 px (high-res). Keep a 3:1 aspect ratio. Other ratios are letterboxed with contain — they are never cropped or stretched.'**
  String get adminBannerSize;

  /// No description provided for @adminBannerLinkHelp.
  ///
  /// In en, this message translates to:
  /// **'Paste an http or https link, or a listing id.'**
  String get adminBannerLinkHelp;

  /// No description provided for @bannerLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'This link could not be opened.'**
  String get bannerLinkFailed;

  /// No description provided for @adminBannerAdd.
  ///
  /// In en, this message translates to:
  /// **'Add banner'**
  String get adminBannerAdd;

  /// No description provided for @adminBannerEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get adminBannerEdit;

  /// No description provided for @adminBannerDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete banner'**
  String get adminBannerDelete;

  /// No description provided for @adminBannerActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminBannerActive;

  /// No description provided for @sectionFeaturedListings.
  ///
  /// In en, this message translates to:
  /// **'Featured Classified Listings'**
  String get sectionFeaturedListings;

  /// No description provided for @featuredEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No featured listings yet'**
  String get featuredEmptyTitle;

  /// No description provided for @featuredEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'Featured listings appear here when they are available.'**
  String get featuredEmptyMessage;

  /// No description provided for @rateApp.
  ///
  /// In en, this message translates to:
  /// **'Rate App'**
  String get rateApp;

  /// No description provided for @vehicleStepProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {step} of 2'**
  String vehicleStepProgress(int step);

  /// No description provided for @vehicleStepContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get vehicleStepContinue;

  /// No description provided for @vehicleStepBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get vehicleStepBack;

  /// No description provided for @platePrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'License plate'**
  String get platePrivacyTitle;

  /// No description provided for @platePrivacyHint.
  ///
  /// In en, this message translates to:
  /// **'Drag the dark box over the plate, then choose whether the published photo keeps it visible.'**
  String get platePrivacyHint;

  /// No description provided for @platePrivacyShow.
  ///
  /// In en, this message translates to:
  /// **'Show license plate'**
  String get platePrivacyShow;

  /// No description provided for @platePrivacyHide.
  ///
  /// In en, this message translates to:
  /// **'Cover the plate with the ALSOOR mark'**
  String get platePrivacyHide;

  /// No description provided for @platePrivacyFailed.
  ///
  /// In en, this message translates to:
  /// **'The plate could not be covered. Move the mark and try again. The original photo is not published.'**
  String get platePrivacyFailed;

  /// No description provided for @platePrivacyWorking.
  ///
  /// In en, this message translates to:
  /// **'Covering the plate…'**
  String get platePrivacyWorking;

  /// No description provided for @platePrivacyReview.
  ///
  /// In en, this message translates to:
  /// **'This is the photo that will be published. The plate is covered.'**
  String get platePrivacyReview;

  /// No description provided for @platePrivacyUse.
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get platePrivacyUse;

  /// No description provided for @platePrivacyPhotos.
  ///
  /// In en, this message translates to:
  /// **'You can cover the license plate before a vehicle photo is published.'**
  String get platePrivacyPhotos;

  /// No description provided for @vehicleSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get vehicleSectionAppearance;

  /// No description provided for @vehicleSectionMechanical.
  ///
  /// In en, this message translates to:
  /// **'Mechanical'**
  String get vehicleSectionMechanical;

  /// No description provided for @vehicleSectionEquipment.
  ///
  /// In en, this message translates to:
  /// **'Equipment'**
  String get vehicleSectionEquipment;

  /// No description provided for @vehicleSectionSale.
  ///
  /// In en, this message translates to:
  /// **'Sale details'**
  String get vehicleSectionSale;

  /// No description provided for @vehicleCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get vehicleCondition;

  /// No description provided for @vehicleConditionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get vehicleConditionNew;

  /// No description provided for @vehicleConditionUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get vehicleConditionUsed;

  /// No description provided for @vehicleConditionScrap.
  ///
  /// In en, this message translates to:
  /// **'Scrap'**
  String get vehicleConditionScrap;

  /// No description provided for @vehicleInspection.
  ///
  /// In en, this message translates to:
  /// **'Inspection report'**
  String get vehicleInspection;

  /// No description provided for @vehicleInspectionHint.
  ///
  /// In en, this message translates to:
  /// **'Optional PDF, JPG, PNG, or WEBP, up to 10 MB.'**
  String get vehicleInspectionHint;

  /// No description provided for @vehicleInspectionReady.
  ///
  /// In en, this message translates to:
  /// **'Inspection report attached'**
  String get vehicleInspectionReady;

  /// No description provided for @vehicleInspectionRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove report'**
  String get vehicleInspectionRemove;

  /// No description provided for @vehicleOpenInspection.
  ///
  /// In en, this message translates to:
  /// **'Open inspection report'**
  String get vehicleOpenInspection;

  /// No description provided for @vehicleFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Vehicle'**
  String get vehicleFilterTitle;

  /// No description provided for @filterBrand.
  ///
  /// In en, this message translates to:
  /// **'Brand'**
  String get filterBrand;

  /// No description provided for @filterModel.
  ///
  /// In en, this message translates to:
  /// **'Model'**
  String get filterModel;

  /// No description provided for @filterYearFrom.
  ///
  /// In en, this message translates to:
  /// **'Year from'**
  String get filterYearFrom;

  /// No description provided for @filterYearTo.
  ///
  /// In en, this message translates to:
  /// **'Year to'**
  String get filterYearTo;

  /// No description provided for @filterOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get filterOrigin;

  /// No description provided for @filterMileageFrom.
  ///
  /// In en, this message translates to:
  /// **'Mileage from (km)'**
  String get filterMileageFrom;

  /// No description provided for @filterMileageTo.
  ///
  /// In en, this message translates to:
  /// **'Mileage to (km)'**
  String get filterMileageTo;

  /// No description provided for @filterCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get filterCondition;

  /// No description provided for @filterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get filterAll;

  /// No description provided for @filters.
  ///
  /// In en, this message translates to:
  /// **'Filters'**
  String get filters;

  /// No description provided for @filterListings.
  ///
  /// In en, this message translates to:
  /// **'Filter Listings'**
  String get filterListings;

  /// No description provided for @applyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply Filters'**
  String get applyFilters;

  /// No description provided for @filterReset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get filterReset;

  /// No description provided for @searchMatchCount.
  ///
  /// In en, this message translates to:
  /// **'{count} ads'**
  String searchMatchCount(int count);

  /// No description provided for @noticeToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get noticeToday;

  /// No description provided for @noticeYesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get noticeYesterday;

  /// No description provided for @noticeOlder.
  ///
  /// In en, this message translates to:
  /// **'Older'**
  String get noticeOlder;

  /// No description provided for @addAdPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get addAdPreview;

  /// No description provided for @closeFilters.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get closeFilters;

  /// No description provided for @filterTransmission.
  ///
  /// In en, this message translates to:
  /// **'Transmission'**
  String get filterTransmission;

  /// No description provided for @filterFuel.
  ///
  /// In en, this message translates to:
  /// **'Fuel'**
  String get filterFuel;

  /// No description provided for @filterInspection.
  ///
  /// In en, this message translates to:
  /// **'Inspection'**
  String get filterInspection;

  /// No description provided for @filterPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment'**
  String get filterPayment;

  /// No description provided for @vehicleHubNewCars.
  ///
  /// In en, this message translates to:
  /// **'New Cars'**
  String get vehicleHubNewCars;

  /// No description provided for @vehicleHubUsedCars.
  ///
  /// In en, this message translates to:
  /// **'Used Cars'**
  String get vehicleHubUsedCars;

  /// No description provided for @vehicleHubScrapCars.
  ///
  /// In en, this message translates to:
  /// **'Scrap Cars'**
  String get vehicleHubScrapCars;

  /// No description provided for @vehicleHubMotorcycles.
  ///
  /// In en, this message translates to:
  /// **'Motorcycles'**
  String get vehicleHubMotorcycles;

  /// No description provided for @vehicleHubBoats.
  ///
  /// In en, this message translates to:
  /// **'Boats and Jet Skis'**
  String get vehicleHubBoats;

  /// No description provided for @vehicleHubParts.
  ///
  /// In en, this message translates to:
  /// **'Vehicle Spare Parts'**
  String get vehicleHubParts;

  /// No description provided for @vehicleHubTrucks.
  ///
  /// In en, this message translates to:
  /// **'Trucks and Equipment'**
  String get vehicleHubTrucks;

  /// No description provided for @vehicleHubNewBadge.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get vehicleHubNewBadge;

  /// No description provided for @vehicleOriginHeading.
  ///
  /// In en, this message translates to:
  /// **'Browse by Manufacturer Origin'**
  String get vehicleOriginHeading;

  /// No description provided for @vehicleOriginUsa.
  ///
  /// In en, this message translates to:
  /// **'USA'**
  String get vehicleOriginUsa;

  /// No description provided for @vehicleOriginChina.
  ///
  /// In en, this message translates to:
  /// **'China'**
  String get vehicleOriginChina;

  /// No description provided for @vehicleOriginJapan.
  ///
  /// In en, this message translates to:
  /// **'Japan'**
  String get vehicleOriginJapan;

  /// No description provided for @vehicleOriginGermany.
  ///
  /// In en, this message translates to:
  /// **'Germany'**
  String get vehicleOriginGermany;

  /// No description provided for @vehicleOriginEurope.
  ///
  /// In en, this message translates to:
  /// **'Europe'**
  String get vehicleOriginEurope;

  /// No description provided for @vehicleOriginSouthKorea.
  ///
  /// In en, this message translates to:
  /// **'South Korea'**
  String get vehicleOriginSouthKorea;

  /// No description provided for @vehicleOriginEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching cars'**
  String get vehicleOriginEmptyTitle;

  /// No description provided for @vehicleOriginEmptyMessage.
  ///
  /// In en, this message translates to:
  /// **'No cars from this manufacturer origin are listed in the selected country.'**
  String get vehicleOriginEmptyMessage;

  /// No description provided for @vehicleManufacturerOrigin.
  ///
  /// In en, this message translates to:
  /// **'Brand Country of Origin'**
  String get vehicleManufacturerOrigin;

  /// No description provided for @vehicleOriginDetected.
  ///
  /// In en, this message translates to:
  /// **'Detected from the selected brand'**
  String get vehicleOriginDetected;

  /// No description provided for @vehicleOriginUnknown.
  ///
  /// In en, this message translates to:
  /// **'This brand has no verified country of origin'**
  String get vehicleOriginUnknown;

  /// No description provided for @categorySensitiveServiceNotice.
  ///
  /// In en, this message translates to:
  /// **'This is an advertisement. ALSOOR does not confirm a license, permit, or official status.'**
  String get categorySensitiveServiceNotice;

  /// No description provided for @categoryAccountSafetyNotice.
  ///
  /// In en, this message translates to:
  /// **'Do not include a password, login code, or recovery code.'**
  String get categoryAccountSafetyNotice;

  /// No description provided for @addAdOriginMismatch.
  ///
  /// In en, this message translates to:
  /// **'This country does not match the selected brand.'**
  String get addAdOriginMismatch;

  /// No description provided for @adminCategoryImages.
  ///
  /// In en, this message translates to:
  /// **'Category images'**
  String get adminCategoryImages;

  /// No description provided for @adminCategoryImageChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get adminCategoryImageChoose;

  /// No description provided for @adminCategoryImageSave.
  ///
  /// In en, this message translates to:
  /// **'Save image'**
  String get adminCategoryImageSave;

  /// No description provided for @adminCategoryImageRestore.
  ///
  /// In en, this message translates to:
  /// **'Restore default image'**
  String get adminCategoryImageRestore;

  /// No description provided for @adminCategoryImageSaved.
  ///
  /// In en, this message translates to:
  /// **'Image saved'**
  String get adminCategoryImageSaved;

  /// No description provided for @adminCategoryImageInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use a JPG, PNG, or WEBP image up to 5 MB.'**
  String get adminCategoryImageInvalid;

  /// No description provided for @adminCategoryImageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No categories match your search.'**
  String get adminCategoryImageEmpty;

  /// No description provided for @adminCategoryImageCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current image'**
  String get adminCategoryImageCurrent;

  /// No description provided for @categoryAnimalClaimNotice.
  ///
  /// In en, this message translates to:
  /// **'This is the seller\'s description. ALSOOR does not confirm health, vaccination, or pedigree.'**
  String get categoryAnimalClaimNotice;

  /// No description provided for @categoryAuthenticityNotice.
  ///
  /// In en, this message translates to:
  /// **'Authenticity details are supplied by the seller. ALSOOR does not verify them.'**
  String get categoryAuthenticityNotice;

  /// No description provided for @categoryJobPreferenceNotice.
  ///
  /// In en, this message translates to:
  /// **'Nationality and gender preferences are optional and must follow the law that applies to this job.'**
  String get categoryJobPreferenceNotice;

  /// No description provided for @jobVacancyTitle.
  ///
  /// In en, this message translates to:
  /// **'Job title'**
  String get jobVacancyTitle;

  /// No description provided for @jobSeekerTitle.
  ///
  /// In en, this message translates to:
  /// **'Desired job title'**
  String get jobSeekerTitle;

  /// No description provided for @jobApplicationsClosed.
  ///
  /// In en, this message translates to:
  /// **'Applications Closed'**
  String get jobApplicationsClosed;

  /// No description provided for @jobApplicationsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get jobApplicationsOpen;

  /// No description provided for @jobApplicationStatus.
  ///
  /// In en, this message translates to:
  /// **'Application status'**
  String get jobApplicationStatus;

  /// No description provided for @jobFilterAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get jobFilterAny;

  /// No description provided for @jobSalaryFrom.
  ///
  /// In en, this message translates to:
  /// **'Salary from'**
  String get jobSalaryFrom;

  /// No description provided for @jobSalaryTo.
  ///
  /// In en, this message translates to:
  /// **'Salary to'**
  String get jobSalaryTo;

  /// No description provided for @jobExperienceFilter.
  ///
  /// In en, this message translates to:
  /// **'Minimum years'**
  String get jobExperienceFilter;

  /// No description provided for @browsePriceFrom.
  ///
  /// In en, this message translates to:
  /// **'Min Price'**
  String get browsePriceFrom;

  /// No description provided for @browsePriceTo.
  ///
  /// In en, this message translates to:
  /// **'Max Price'**
  String get browsePriceTo;

  /// No description provided for @browseResetFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get browseResetFilters;

  /// No description provided for @browseListView.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get browseListView;

  /// No description provided for @browseGridView.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get browseGridView;

  /// No description provided for @browseSliderView.
  ///
  /// In en, this message translates to:
  /// **'Slider'**
  String get browseSliderView;

  /// No description provided for @browseNoMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching listings'**
  String get browseNoMatches;

  /// No description provided for @browseNoMatchesMessage.
  ///
  /// In en, this message translates to:
  /// **'No listings match these filters in the selected country.'**
  String get browseNoMatchesMessage;

  /// No description provided for @browseInvalidRange.
  ///
  /// In en, this message translates to:
  /// **'The minimum is higher than the maximum.'**
  String get browseInvalidRange;

  /// No description provided for @discardAttributesTitle.
  ///
  /// In en, this message translates to:
  /// **'Change category?'**
  String get discardAttributesTitle;

  /// No description provided for @discardAttributesBody.
  ///
  /// In en, this message translates to:
  /// **'Fields that do not belong to the new category will be removed. Saved fields that still apply are kept.'**
  String get discardAttributesBody;

  /// No description provided for @discardAttributesConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove those fields'**
  String get discardAttributesConfirm;

  /// No description provided for @browseCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get browseCancel;

  /// No description provided for @continueBrowsing.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueBrowsing;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortNewest.
  ///
  /// In en, this message translates to:
  /// **'Newest'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In en, this message translates to:
  /// **'Oldest'**
  String get sortOldest;

  /// No description provided for @sortPriceLow.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get sortPriceLow;

  /// No description provided for @sortPriceHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get sortPriceHigh;

  /// No description provided for @sortYear.
  ///
  /// In en, this message translates to:
  /// **'Year: newest'**
  String get sortYear;

  /// No description provided for @sortYearOldest.
  ///
  /// In en, this message translates to:
  /// **'Year: oldest'**
  String get sortYearOldest;

  /// No description provided for @sortMileage.
  ///
  /// In en, this message translates to:
  /// **'Mileage: lowest'**
  String get sortMileage;

  /// No description provided for @sortMileageHigh.
  ///
  /// In en, this message translates to:
  /// **'Mileage: highest'**
  String get sortMileageHigh;

  /// No description provided for @soldConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm the sale'**
  String get soldConfirmTitle;

  /// No description provided for @soldConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to mark this listing as sold?'**
  String get soldConfirmBody;

  /// No description provided for @soldConfirmAction.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get soldConfirmAction;

  /// No description provided for @soldSuccess.
  ///
  /// In en, this message translates to:
  /// **'The listing is marked as sold.'**
  String get soldSuccess;

  /// No description provided for @markAvailable.
  ///
  /// In en, this message translates to:
  /// **'Mark as available again'**
  String get markAvailable;

  /// No description provided for @markAvailableSuccess.
  ///
  /// In en, this message translates to:
  /// **'The listing is available again.'**
  String get markAvailableSuccess;

  /// No description provided for @pinPromptTitle.
  ///
  /// In en, this message translates to:
  /// **'Want to pin your listing? Contact administration.'**
  String get pinPromptTitle;

  /// No description provided for @pinPromptBody.
  ///
  /// In en, this message translates to:
  /// **'Contacting administration does not pin the listing.'**
  String get pinPromptBody;

  /// No description provided for @pinPromptContact.
  ///
  /// In en, this message translates to:
  /// **'Contact administration'**
  String get pinPromptContact;

  /// No description provided for @pinPromptDismiss.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get pinPromptDismiss;

  /// No description provided for @removeProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove profile picture'**
  String get removeProfilePhoto;

  /// No description provided for @removeProfilePhotoBody.
  ///
  /// In en, this message translates to:
  /// **'Your profile will show the default picture. This does not delete shared files.'**
  String get removeProfilePhotoBody;

  /// No description provided for @requestVerification.
  ///
  /// In en, this message translates to:
  /// **'Verify Your Account'**
  String get requestVerification;

  /// No description provided for @accountVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Account verification'**
  String get accountVerificationTitle;

  /// No description provided for @accountVerificationAuth.
  ///
  /// In en, this message translates to:
  /// **'Sign in to ask ALSOOR to verify your account.'**
  String get accountVerificationAuth;

  /// No description provided for @accountVerificationExplanation.
  ///
  /// In en, this message translates to:
  /// **'This request goes to ALSOOR administration. Your account stays unverified until an administrator approves it.'**
  String get accountVerificationExplanation;

  /// No description provided for @accountVerificationSubject.
  ///
  /// In en, this message translates to:
  /// **'I would like to verify my account'**
  String get accountVerificationSubject;

  /// No description provided for @accountVerificationMessageLabel.
  ///
  /// In en, this message translates to:
  /// **'Additional message (optional)'**
  String get accountVerificationMessageLabel;

  /// No description provided for @accountVerificationSent.
  ///
  /// In en, this message translates to:
  /// **'Your verification request was sent to administration.'**
  String get accountVerificationSent;

  /// No description provided for @accountVerificationAlready.
  ///
  /// In en, this message translates to:
  /// **'This account is already verified.'**
  String get accountVerificationAlready;

  /// No description provided for @verificationExplanation.
  ///
  /// In en, this message translates to:
  /// **'Administration has verified this account under its verification process.'**
  String get verificationExplanation;

  /// No description provided for @browseCountryHint.
  ///
  /// In en, this message translates to:
  /// **'Choose the country whose listings you want to see'**
  String get browseCountryHint;

  /// No description provided for @adminPin.
  ///
  /// In en, this message translates to:
  /// **'Pin'**
  String get adminPin;

  /// No description provided for @adminUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin'**
  String get adminUnpin;

  /// No description provided for @adminShow.
  ///
  /// In en, this message translates to:
  /// **'Show'**
  String get adminShow;

  /// No description provided for @adminDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get adminDelete;

  /// No description provided for @adminHomepageCopy.
  ///
  /// In en, this message translates to:
  /// **'Homepage text'**
  String get adminHomepageCopy;

  /// No description provided for @adminHomepageCopyHelp.
  ///
  /// In en, this message translates to:
  /// **'This is the buy-and-sell headline on the home screen. Arabic and English are saved separately.'**
  String get adminHomepageCopyHelp;

  /// No description provided for @adminHomepageCopyEn.
  ///
  /// In en, this message translates to:
  /// **'English headline'**
  String get adminHomepageCopyEn;

  /// No description provided for @adminHomepageCopyAr.
  ///
  /// In en, this message translates to:
  /// **'Arabic headline'**
  String get adminHomepageCopyAr;

  /// No description provided for @adminHomepageCopyInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter both headlines, with no more than 120 characters each.'**
  String get adminHomepageCopyInvalid;

  /// No description provided for @adminHomepageCopySaved.
  ///
  /// In en, this message translates to:
  /// **'Homepage text saved.'**
  String get adminHomepageCopySaved;

  /// No description provided for @adminHomepageSloganSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'The homepage slogan could not be saved. The previous setting is restored.'**
  String get adminHomepageSloganSaveFailed;

  /// No description provided for @adminRestoreTitle.
  ///
  /// In en, this message translates to:
  /// **'Restore this advertisement?'**
  String get adminRestoreTitle;

  /// No description provided for @adminRestoreBody.
  ///
  /// In en, this message translates to:
  /// **'The advertisement becomes visible again.'**
  String get adminRestoreBody;

  /// No description provided for @adminListingDeleted.
  ///
  /// In en, this message translates to:
  /// **'Advertisement deleted.'**
  String get adminListingDeleted;

  /// No description provided for @adminListingRestored.
  ///
  /// In en, this message translates to:
  /// **'Advertisement restored.'**
  String get adminListingRestored;

  /// No description provided for @adminListingHidden.
  ///
  /// In en, this message translates to:
  /// **'Advertisement hidden.'**
  String get adminListingHidden;

  /// No description provided for @adminListingShown.
  ///
  /// In en, this message translates to:
  /// **'Advertisement shown.'**
  String get adminListingShown;

  /// No description provided for @adminListingPinned.
  ///
  /// In en, this message translates to:
  /// **'Advertisement pinned.'**
  String get adminListingPinned;

  /// No description provided for @adminListingUnpinned.
  ///
  /// In en, this message translates to:
  /// **'Advertisement unpinned.'**
  String get adminListingUnpinned;

  /// No description provided for @pinnedListing.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get pinnedListing;

  /// No description provided for @verificationConsentTitle.
  ///
  /// In en, this message translates to:
  /// **'Verification conditions'**
  String get verificationConsentTitle;

  /// No description provided for @verificationConditionEmail.
  ///
  /// In en, this message translates to:
  /// **'The account must have a confirmed email address.'**
  String get verificationConditionEmail;

  /// No description provided for @verificationConditionPhone.
  ///
  /// In en, this message translates to:
  /// **'A mobile phone number is not required for verification.'**
  String get verificationConditionPhone;

  /// No description provided for @verificationConditionOwner.
  ///
  /// In en, this message translates to:
  /// **'You must be the legitimate owner of this account.'**
  String get verificationConditionOwner;

  /// No description provided for @verificationConditionDocument.
  ///
  /// In en, this message translates to:
  /// **'You must provide a valid government-issued identity document.'**
  String get verificationConditionDocument;

  /// No description provided for @verificationConditionSelfie.
  ///
  /// In en, this message translates to:
  /// **'You must submit a clear selfie that shows your face.'**
  String get verificationConditionSelfie;

  /// No description provided for @verificationConditionMatch.
  ///
  /// In en, this message translates to:
  /// **'The identity document must belong to you.'**
  String get verificationConditionMatch;

  /// No description provided for @verificationConditionAccount.
  ///
  /// In en, this message translates to:
  /// **'The account must not be suspended or involved in confirmed fraud or impersonation.'**
  String get verificationConditionAccount;

  /// No description provided for @verificationConditionFalse.
  ///
  /// In en, this message translates to:
  /// **'False or manipulated documents may lead to rejection or revocation.'**
  String get verificationConditionFalse;

  /// No description provided for @verificationConditionMeaning.
  ///
  /// In en, this message translates to:
  /// **'Verification means the account identity was reviewed. It does not guarantee listings, products, payments, or transactions.'**
  String get verificationConditionMeaning;

  /// No description provided for @verificationConditionMore.
  ///
  /// In en, this message translates to:
  /// **'Administration may ask for more information or reject the request when verification cannot be completed.'**
  String get verificationConditionMore;

  /// No description provided for @verificationConditionRevoke.
  ///
  /// In en, this message translates to:
  /// **'Verification may be revoked if the account later violates these conditions.'**
  String get verificationConditionRevoke;

  /// No description provided for @verificationPrivacyTitle.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get verificationPrivacyTitle;

  /// No description provided for @verificationPrivacyBody.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR collects the identity document photo, the selfie, your account identifier, your confirmed email address, the time you consent, and the administrator\'s decision. They are collected so an administrator can compare the photographs and decide whether to verify the account. Only you and authorized ALSOOR administrators can open the photographs. They are not shown on your public profile, in listing feeds, or in analytics. After a request is rejected, the photographs are kept for 30 days from that rejection decision and are then deleted from private storage. If verification is later revoked, the photographs are kept for 30 days from the revocation and are then deleted. Photographs for an account that is still verified are kept until ALSOOR approves a separate retention period. Pending requests, and requests that ask for new photographs, are not deleted automatically. The verification decision and its audit history are kept after the photographs are deleted.'**
  String get verificationPrivacyBody;

  /// No description provided for @verificationConsentOff.
  ///
  /// In en, this message translates to:
  /// **'Not Agreed'**
  String get verificationConsentOff;

  /// No description provided for @verificationConsentOn.
  ///
  /// In en, this message translates to:
  /// **'I Agree to the Terms'**
  String get verificationConsentOn;

  /// No description provided for @verificationAgree.
  ///
  /// In en, this message translates to:
  /// **'Agree & Continue'**
  String get verificationAgree;

  /// No description provided for @verificationEmailRequired.
  ///
  /// In en, this message translates to:
  /// **'Confirm your email address before submitting a verification request.'**
  String get verificationEmailRequired;

  /// No description provided for @verificationUploadTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity documents'**
  String get verificationUploadTitle;

  /// No description provided for @verificationIdentityLabel.
  ///
  /// In en, this message translates to:
  /// **'Identity document photo'**
  String get verificationIdentityLabel;

  /// No description provided for @verificationSelfieLabel.
  ///
  /// In en, this message translates to:
  /// **'Selfie photo'**
  String get verificationSelfieLabel;

  /// No description provided for @verificationReplace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get verificationReplace;

  /// No description provided for @verificationChoosePhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a photo'**
  String get verificationChoosePhoto;

  /// No description provided for @verificationFileType.
  ///
  /// In en, this message translates to:
  /// **'Use a JPEG, PNG, or WebP photo.'**
  String get verificationFileType;

  /// No description provided for @verificationFileSize.
  ///
  /// In en, this message translates to:
  /// **'Each photo must be 8 MB or smaller.'**
  String get verificationFileSize;

  /// No description provided for @verificationUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'The upload did not finish. Check the photos and try again.'**
  String get verificationUploadFailed;

  /// No description provided for @verificationSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit Verification Request'**
  String get verificationSubmit;

  /// No description provided for @verificationStatusReview.
  ///
  /// In en, this message translates to:
  /// **'Under Review'**
  String get verificationStatusReview;

  /// No description provided for @verificationStatusVerified.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get verificationStatusVerified;

  /// No description provided for @verificationStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get verificationStatusRejected;

  /// No description provided for @verificationStatusResubmit.
  ///
  /// In en, this message translates to:
  /// **'Resubmission Required'**
  String get verificationStatusResubmit;

  /// No description provided for @verificationStatusRevoked.
  ///
  /// In en, this message translates to:
  /// **'Verification was removed. You can submit a new request.'**
  String get verificationStatusRevoked;

  /// No description provided for @verificationStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Verification expired. An administrator must approve the renewal.'**
  String get verificationStatusExpired;

  /// No description provided for @verificationValidUntil.
  ///
  /// In en, this message translates to:
  /// **'Valid until'**
  String get verificationValidUntil;

  /// No description provided for @verificationLicenseLabel.
  ///
  /// In en, this message translates to:
  /// **'Commercial license document'**
  String get verificationLicenseLabel;

  /// No description provided for @verificationLicenseMissing.
  ///
  /// In en, this message translates to:
  /// **'Register the company license number before requesting verification.'**
  String get verificationLicenseMissing;

  /// No description provided for @verificationLicenseMismatch.
  ///
  /// In en, this message translates to:
  /// **'The license number does not match the registered commercial license.'**
  String get verificationLicenseMismatch;

  /// No description provided for @verificationChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get verificationChooseFile;

  /// No description provided for @verificationRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get verificationRetry;

  /// No description provided for @verificationArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get verificationArchive;

  /// No description provided for @verificationArchiveTitle.
  ///
  /// In en, this message translates to:
  /// **'Archive this request?'**
  String get verificationArchiveTitle;

  /// No description provided for @verificationArchiveBody.
  ///
  /// In en, this message translates to:
  /// **'The request leaves the active queue. Current verification stays unchanged, and the decision remains in Review History.'**
  String get verificationArchiveBody;

  /// No description provided for @verificationArchiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive request'**
  String get verificationArchiveConfirm;

  /// No description provided for @reviewHistoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No review history yet.'**
  String get reviewHistoryEmpty;

  /// No description provided for @reviewHistoryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Review history is unavailable.'**
  String get reviewHistoryUnavailable;

  /// No description provided for @reviewHistorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search by name or account'**
  String get reviewHistorySearch;

  /// No description provided for @reviewHistoryAllDecisions.
  ///
  /// In en, this message translates to:
  /// **'All decisions'**
  String get reviewHistoryAllDecisions;

  /// No description provided for @reviewHistoryRenewed.
  ///
  /// In en, this message translates to:
  /// **'Renewed'**
  String get reviewHistoryRenewed;

  /// No description provided for @reviewHistoryRevoked.
  ///
  /// In en, this message translates to:
  /// **'Revoked'**
  String get reviewHistoryRevoked;

  /// No description provided for @reviewHistoryExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get reviewHistoryExpired;

  /// No description provided for @reviewHistoryArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get reviewHistoryArchived;

  /// No description provided for @reviewHistorySubmitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get reviewHistorySubmitted;

  /// No description provided for @reviewHistoryActor.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get reviewHistoryActor;

  /// No description provided for @reviewHistoryRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get reviewHistoryRequest;

  /// No description provided for @reviewHistoryWhen.
  ///
  /// In en, this message translates to:
  /// **'Decision time'**
  String get reviewHistoryWhen;

  /// No description provided for @reviewHistoryAccount.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get reviewHistoryAccount;

  /// No description provided for @verificationDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A verification request is already under review.'**
  String get verificationDuplicate;

  /// No description provided for @verificationResubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit again'**
  String get verificationResubmit;

  /// No description provided for @adminVerificationRequests.
  ///
  /// In en, this message translates to:
  /// **'Verification Requests'**
  String get adminVerificationRequests;

  /// No description provided for @verificationAdminEmpty.
  ///
  /// In en, this message translates to:
  /// **'No verification requests yet.'**
  String get verificationAdminEmpty;

  /// No description provided for @verificationAdminApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get verificationAdminApprove;

  /// No description provided for @verificationAdminReject.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get verificationAdminReject;

  /// No description provided for @verificationAdminResubmit.
  ///
  /// In en, this message translates to:
  /// **'Request resubmission'**
  String get verificationAdminResubmit;

  /// No description provided for @verificationAdminHistory.
  ///
  /// In en, this message translates to:
  /// **'Previous decisions'**
  String get verificationAdminHistory;

  /// No description provided for @verificationSubmittedOn.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get verificationSubmittedOn;

  /// No description provided for @adminStories.
  ///
  /// In en, this message translates to:
  /// **'Official stories'**
  String get adminStories;

  /// No description provided for @storyRingLabel.
  ///
  /// In en, this message translates to:
  /// **'ALSOOR'**
  String get storyRingLabel;

  /// No description provided for @storyPublish.
  ///
  /// In en, this message translates to:
  /// **'Publish story'**
  String get storyPublish;

  /// No description provided for @storyTextHint.
  ///
  /// In en, this message translates to:
  /// **'Write a story'**
  String get storyTextHint;

  /// No description provided for @storyPhoto.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get storyPhoto;

  /// No description provided for @storyVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get storyVideo;

  /// No description provided for @storyDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete story'**
  String get storyDelete;

  /// No description provided for @storyViewers.
  ///
  /// In en, this message translates to:
  /// **'Viewers'**
  String get storyViewers;

  /// No description provided for @storyExpired.
  ///
  /// In en, this message translates to:
  /// **'This story is no longer available'**
  String get storyExpired;

  /// No description provided for @storyLike.
  ///
  /// In en, this message translates to:
  /// **'Like'**
  String get storyLike;

  /// No description provided for @storyUnlike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get storyUnlike;

  /// No description provided for @storyFollow.
  ///
  /// In en, this message translates to:
  /// **'Follow'**
  String get storyFollow;

  /// No description provided for @storyFollowing.
  ///
  /// In en, this message translates to:
  /// **'Following'**
  String get storyFollowing;

  /// No description provided for @storyEmpty.
  ///
  /// In en, this message translates to:
  /// **'No active stories'**
  String get storyEmpty;

  /// No description provided for @storySaved.
  ///
  /// In en, this message translates to:
  /// **'Story published'**
  String get storySaved;

  /// No description provided for @storyFailed.
  ///
  /// In en, this message translates to:
  /// **'The story could not be published'**
  String get storyFailed;

  /// No description provided for @storyTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large'**
  String get storyTooLarge;

  /// No description provided for @storyTooLong.
  ///
  /// In en, this message translates to:
  /// **'Sorry, the maximum video length is one minute.'**
  String get storyTooLong;

  /// No description provided for @storyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The official account is not ready for stories yet'**
  String get storyUnavailable;

  /// No description provided for @storyMediaFailed.
  ///
  /// In en, this message translates to:
  /// **'This story could not be loaded'**
  String get storyMediaFailed;

  /// No description provided for @storyRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get storyRetry;

  /// No description provided for @storyUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file cannot be played on this device'**
  String get storyUnsupported;

  /// No description provided for @userIdLabel.
  ///
  /// In en, this message translates to:
  /// **'User ID'**
  String get userIdLabel;

  /// No description provided for @profilePhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get profilePhoneLabel;

  /// No description provided for @previewBackToEdit.
  ///
  /// In en, this message translates to:
  /// **'Back to editing'**
  String get previewBackToEdit;

  /// No description provided for @previewCurrency.
  ///
  /// In en, this message translates to:
  /// **'Currency'**
  String get previewCurrency;

  /// No description provided for @previewVideoReady.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get previewVideoReady;

  /// No description provided for @previewPlateApplied.
  ///
  /// In en, this message translates to:
  /// **'Applied to the photo'**
  String get previewPlateApplied;

  /// No description provided for @userIdCopied.
  ///
  /// In en, this message translates to:
  /// **'User ID copied'**
  String get userIdCopied;

  /// No description provided for @officialAdministration.
  ///
  /// In en, this message translates to:
  /// **'Administration'**
  String get officialAdministration;

  /// No description provided for @adminTotalUsers.
  ///
  /// In en, this message translates to:
  /// **'Total Users'**
  String get adminTotalUsers;

  /// No description provided for @adminUsersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No users match these filters.'**
  String get adminUsersEmpty;

  /// No description provided for @adminUsersFailed.
  ///
  /// In en, this message translates to:
  /// **'Users could not be loaded.'**
  String get adminUsersFailed;

  /// No description provided for @adminFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get adminFilterAll;

  /// No description provided for @adminFilterType.
  ///
  /// In en, this message translates to:
  /// **'Account type'**
  String get adminFilterType;

  /// No description provided for @adminFilterVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get adminFilterVerification;

  /// No description provided for @adminFilterStatus.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get adminFilterStatus;

  /// No description provided for @adminStatusActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get adminStatusActive;

  /// No description provided for @adminStatusSuspended.
  ///
  /// In en, this message translates to:
  /// **'Suspended'**
  String get adminStatusSuspended;

  /// No description provided for @adminStatusBanned.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get adminStatusBanned;

  /// No description provided for @adminVerifiedFilter.
  ///
  /// In en, this message translates to:
  /// **'Verified'**
  String get adminVerifiedFilter;

  /// No description provided for @adminUnverifiedFilter.
  ///
  /// In en, this message translates to:
  /// **'Unverified'**
  String get adminUnverifiedFilter;

  /// No description provided for @adminActions.
  ///
  /// In en, this message translates to:
  /// **'Actions'**
  String get adminActions;

  /// No description provided for @adminConfirmVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify this account?'**
  String get adminConfirmVerify;

  /// No description provided for @adminConfirmRevoke.
  ///
  /// In en, this message translates to:
  /// **'Revoke verification for this account?'**
  String get adminConfirmRevoke;

  /// No description provided for @adminLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get adminLoadMore;

  /// No description provided for @statsToday.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get statsToday;

  /// No description provided for @statsLast7Days.
  ///
  /// In en, this message translates to:
  /// **'Last 7 days'**
  String get statsLast7Days;

  /// No description provided for @statsLast30Days.
  ///
  /// In en, this message translates to:
  /// **'Last 30 days'**
  String get statsLast30Days;

  /// No description provided for @statsCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom range'**
  String get statsCustomRange;

  /// No description provided for @statsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get statsUnavailable;

  /// No description provided for @statsLifetime.
  ///
  /// In en, this message translates to:
  /// **'Lifetime'**
  String get statsLifetime;

  /// No description provided for @statsNewToday.
  ///
  /// In en, this message translates to:
  /// **'New today'**
  String get statsNewToday;

  /// No description provided for @statsNewWeek.
  ///
  /// In en, this message translates to:
  /// **'New this week'**
  String get statsNewWeek;

  /// No description provided for @statsNewMonth.
  ///
  /// In en, this message translates to:
  /// **'New this month'**
  String get statsNewMonth;

  /// No description provided for @statsNewInPeriod.
  ///
  /// In en, this message translates to:
  /// **'New in selected period'**
  String get statsNewInPeriod;

  /// No description provided for @statsVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get statsVerification;

  /// No description provided for @statsPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get statsPending;

  /// No description provided for @statsApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get statsApproved;

  /// No description provided for @statsRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get statsRejected;

  /// No description provided for @statsExpiredVerification.
  ///
  /// In en, this message translates to:
  /// **'Expired verification'**
  String get statsExpiredVerification;

  /// No description provided for @statsVerifiedIndividuals.
  ///
  /// In en, this message translates to:
  /// **'Verified individuals'**
  String get statsVerifiedIndividuals;

  /// No description provided for @statsVerifiedCompanies.
  ///
  /// In en, this message translates to:
  /// **'Verified companies'**
  String get statsVerifiedCompanies;

  /// No description provided for @statsActive.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get statsActive;

  /// No description provided for @statsSold.
  ///
  /// In en, this message translates to:
  /// **'Sold'**
  String get statsSold;

  /// No description provided for @statsExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get statsExpired;

  /// No description provided for @statsRemoved.
  ///
  /// In en, this message translates to:
  /// **'Removed listings'**
  String get statsRemoved;

  /// No description provided for @statsPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get statsPinned;

  /// No description provided for @statsByCountry.
  ///
  /// In en, this message translates to:
  /// **'By country'**
  String get statsByCountry;

  /// No description provided for @statsByCategory.
  ///
  /// In en, this message translates to:
  /// **'By primary category'**
  String get statsByCategory;

  /// No description provided for @statsModeration.
  ///
  /// In en, this message translates to:
  /// **'Moderation and support'**
  String get statsModeration;

  /// No description provided for @statsReportsOpen.
  ///
  /// In en, this message translates to:
  /// **'Open reports'**
  String get statsReportsOpen;

  /// No description provided for @statsReportsReview.
  ///
  /// In en, this message translates to:
  /// **'Reports in review'**
  String get statsReportsReview;

  /// No description provided for @statsReportsResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved reports'**
  String get statsReportsResolved;

  /// No description provided for @statsReportsDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed reports'**
  String get statsReportsDismissed;

  /// No description provided for @statsPendingAppeals.
  ///
  /// In en, this message translates to:
  /// **'Pending appeals'**
  String get statsPendingAppeals;

  /// No description provided for @statsConversations.
  ///
  /// In en, this message translates to:
  /// **'Conversations'**
  String get statsConversations;

  /// No description provided for @statsSupport.
  ///
  /// In en, this message translates to:
  /// **'Support inquiries'**
  String get statsSupport;

  /// No description provided for @statsScheduled.
  ///
  /// In en, this message translates to:
  /// **'Scheduled'**
  String get statsScheduled;

  /// No description provided for @statsStories.
  ///
  /// In en, this message translates to:
  /// **'Stories'**
  String get statsStories;

  /// No description provided for @statsActiveStories.
  ///
  /// In en, this message translates to:
  /// **'Active stories'**
  String get statsActiveStories;

  /// No description provided for @statsExpiredStories.
  ///
  /// In en, this message translates to:
  /// **'Expired stories'**
  String get statsExpiredStories;

  /// No description provided for @statsFailed.
  ///
  /// In en, this message translates to:
  /// **'Statistics could not be loaded.'**
  String get statsFailed;

  /// No description provided for @statsTotalUsers.
  ///
  /// In en, this message translates to:
  /// **'Total Users'**
  String get statsTotalUsers;

  /// No description provided for @statsVerifiedUsers.
  ///
  /// In en, this message translates to:
  /// **'Verified Users'**
  String get statsVerifiedUsers;

  /// No description provided for @statsUnverifiedUsers.
  ///
  /// In en, this message translates to:
  /// **'Unverified Users'**
  String get statsUnverifiedUsers;

  /// No description provided for @statsVerificationRequests.
  ///
  /// In en, this message translates to:
  /// **'Total Verification Requests'**
  String get statsVerificationRequests;

  /// No description provided for @statsTotalListings.
  ///
  /// In en, this message translates to:
  /// **'Total Listings'**
  String get statsTotalListings;

  /// No description provided for @statsActiveListings.
  ///
  /// In en, this message translates to:
  /// **'Active Listings'**
  String get statsActiveListings;

  /// No description provided for @statsTotalBanners.
  ///
  /// In en, this message translates to:
  /// **'Total Slider Banners'**
  String get statsTotalBanners;

  /// No description provided for @statsActiveBanners.
  ///
  /// In en, this message translates to:
  /// **'Active Slider Banners'**
  String get statsActiveBanners;

  /// No description provided for @statsSectionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No statistics have been selected for this section yet.'**
  String get statsSectionEmpty;

  /// No description provided for @statsMetricUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get statsMetricUnavailable;

  /// No description provided for @pinNotice.
  ///
  /// In en, this message translates to:
  /// **'Want to pin your listing? Contact live support.'**
  String get pinNotice;

  /// No description provided for @pinInquirySubject.
  ///
  /// In en, this message translates to:
  /// **'طلب تثبيت الإعلان'**
  String get pinInquirySubject;

  /// No description provided for @appealTitle.
  ///
  /// In en, this message translates to:
  /// **'Appeal'**
  String get appealTitle;

  /// No description provided for @appealExplanation.
  ///
  /// In en, this message translates to:
  /// **'Explain why this decision should be reviewed.'**
  String get appealExplanation;

  /// No description provided for @appealSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit appeal'**
  String get appealSubmit;

  /// No description provided for @appealPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get appealPending;

  /// No description provided for @appealAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get appealAccepted;

  /// No description provided for @appealRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get appealRejected;

  /// No description provided for @appealWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get appealWithdrawn;

  /// No description provided for @appealDuplicate.
  ///
  /// In en, this message translates to:
  /// **'A pending appeal already exists for this decision.'**
  String get appealDuplicate;

  /// No description provided for @appealUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This decision cannot be appealed.'**
  String get appealUnavailable;

  /// No description provided for @appealEmpty.
  ///
  /// In en, this message translates to:
  /// **'There is no moderation decision you can appeal.'**
  String get appealEmpty;

  /// No description provided for @appealSent.
  ///
  /// In en, this message translates to:
  /// **'Your appeal was submitted.'**
  String get appealSent;

  /// No description provided for @adminQueueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing is waiting in this queue.'**
  String get adminQueueEmpty;

  /// No description provided for @adminConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get adminConfirmTitle;

  /// No description provided for @adminConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This decision is recorded and cannot be undone from this screen.'**
  String get adminConfirmBody;

  /// No description provided for @adminAllStatuses.
  ///
  /// In en, this message translates to:
  /// **'All statuses'**
  String get adminAllStatuses;

  /// No description provided for @adminCountsFailed.
  ///
  /// In en, this message translates to:
  /// **'Pending counts could not be loaded.'**
  String get adminCountsFailed;

  /// No description provided for @verificationReceived.
  ///
  /// In en, this message translates to:
  /// **'Your account verification request was received.\n\nThe submitted information will be reviewed, and the review can take up to 24 hours.\n\nYou will be notified as soon as the review is finished, whether it is approved or declined.\n\nThank you for your trust.'**
  String get verificationReceived;

  /// No description provided for @verificationCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The front camera could not be opened. Allow camera access and try again.'**
  String get verificationCameraUnavailable;

  /// No description provided for @listingOnBid.
  ///
  /// In en, this message translates to:
  /// **'On bid'**
  String get listingOnBid;

  /// No description provided for @listingCurrentOffer.
  ///
  /// In en, this message translates to:
  /// **'Current highest offer'**
  String get listingCurrentOffer;

  /// No description provided for @listingCurrentOfferField.
  ///
  /// In en, this message translates to:
  /// **'Current highest offer'**
  String get listingCurrentOfferField;

  /// No description provided for @listingPriceNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal price'**
  String get listingPriceNormal;

  /// No description provided for @addAdVideoRecordLimit.
  ///
  /// In en, this message translates to:
  /// **'The maximum recording length is 30 seconds. Recording stops at 30 seconds.'**
  String get addAdVideoRecordLimit;

  /// No description provided for @watermarkSize.
  ///
  /// In en, this message translates to:
  /// **'Watermark size'**
  String get watermarkSize;

  /// No description provided for @watermarkSizeSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get watermarkSizeSmall;

  /// No description provided for @watermarkSizeMedium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get watermarkSizeMedium;

  /// No description provided for @watermarkSizeLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get watermarkSizeLarge;

  /// No description provided for @plateOriginalShow.
  ///
  /// In en, this message translates to:
  /// **'Show license plate'**
  String get plateOriginalShow;

  /// No description provided for @plateOriginalMissing.
  ///
  /// In en, this message translates to:
  /// **'The original photo was not stored, so the covered plate cannot be restored.'**
  String get plateOriginalMissing;

  /// No description provided for @findItTitle.
  ///
  /// In en, this message translates to:
  /// **'Find It For Me'**
  String get findItTitle;

  /// No description provided for @findItSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell sellers what you are looking for. People with a live ad in that category can send an offer.'**
  String get findItSubtitle;

  /// No description provided for @findItMyRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get findItMyRequests;

  /// No description provided for @findItMatching.
  ///
  /// In en, this message translates to:
  /// **'Matching requests'**
  String get findItMatching;

  /// No description provided for @findItCreate.
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get findItCreate;

  /// No description provided for @findItEmptyMineTitle.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get findItEmptyMineTitle;

  /// No description provided for @findItEmptyMineMessage.
  ///
  /// In en, this message translates to:
  /// **'Post what you want and sellers with a matching ad can offer it.'**
  String get findItEmptyMineMessage;

  /// No description provided for @findItEmptyMatchingTitle.
  ///
  /// In en, this message translates to:
  /// **'No matching requests'**
  String get findItEmptyMatchingTitle;

  /// No description provided for @findItEmptyMatchingMessage.
  ///
  /// In en, this message translates to:
  /// **'Requests appear here when you have a live ad in the same category.'**
  String get findItEmptyMatchingMessage;

  /// No description provided for @findItLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load requests.'**
  String get findItLoadFailed;

  /// No description provided for @findItRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get findItRetry;

  /// No description provided for @findItLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get findItLoadMore;

  /// No description provided for @findItStatusAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get findItStatusAll;

  /// No description provided for @findItStatusOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get findItStatusOpen;

  /// No description provided for @findItStatusClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get findItStatusClosed;

  /// No description provided for @findItStatusExpired.
  ///
  /// In en, this message translates to:
  /// **'Expired'**
  String get findItStatusExpired;

  /// No description provided for @findItStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get findItStatusPending;

  /// No description provided for @findItStatusAccepted.
  ///
  /// In en, this message translates to:
  /// **'Accepted'**
  String get findItStatusAccepted;

  /// No description provided for @findItStatusRejected.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get findItStatusRejected;

  /// No description provided for @findItStatusWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'Withdrawn'**
  String get findItStatusWithdrawn;

  /// No description provided for @findItBudgetOptional.
  ///
  /// In en, this message translates to:
  /// **'Max budget (KWD)'**
  String get findItBudgetOptional;

  /// No description provided for @findItNoBudget.
  ///
  /// In en, this message translates to:
  /// **'No budget set'**
  String get findItNoBudget;

  /// No description provided for @findItKwd.
  ///
  /// In en, this message translates to:
  /// **'KWD'**
  String get findItKwd;

  /// No description provided for @findItBudgetAmount.
  ///
  /// In en, this message translates to:
  /// **'{amount} KWD'**
  String findItBudgetAmount(String amount);

  /// No description provided for @findItCondition.
  ///
  /// In en, this message translates to:
  /// **'Condition'**
  String get findItCondition;

  /// No description provided for @findItConditionAny.
  ///
  /// In en, this message translates to:
  /// **'Any condition'**
  String get findItConditionAny;

  /// No description provided for @findItConditionNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get findItConditionNew;

  /// No description provided for @findItConditionLikeNew.
  ///
  /// In en, this message translates to:
  /// **'Like new'**
  String get findItConditionLikeNew;

  /// No description provided for @findItConditionUsed.
  ///
  /// In en, this message translates to:
  /// **'Used'**
  String get findItConditionUsed;

  /// No description provided for @findItConditionRefurbished.
  ///
  /// In en, this message translates to:
  /// **'Refurbished'**
  String get findItConditionRefurbished;

  /// No description provided for @findItConditionForParts.
  ///
  /// In en, this message translates to:
  /// **'For parts'**
  String get findItConditionForParts;

  /// No description provided for @findItConditionScrap.
  ///
  /// In en, this message translates to:
  /// **'Scrap'**
  String get findItConditionScrap;

  /// No description provided for @findItExpires.
  ///
  /// In en, this message translates to:
  /// **'Expiration date'**
  String get findItExpires;

  /// No description provided for @findItExpiresRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a future expiration date.'**
  String get findItExpiresRequired;

  /// No description provided for @findItExpiresOn.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String findItExpiresOn(String date);

  /// No description provided for @findItClosedOn.
  ///
  /// In en, this message translates to:
  /// **'Closed {date}'**
  String findItClosedOn(String date);

  /// No description provided for @findItTitleField.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get findItTitleField;

  /// No description provided for @findItTitleHint.
  ///
  /// In en, this message translates to:
  /// **'What are you looking for?'**
  String get findItTitleHint;

  /// No description provided for @findItTitleInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 120 characters.'**
  String get findItTitleInvalid;

  /// No description provided for @findItDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get findItDescription;

  /// No description provided for @findItDescriptionHint.
  ///
  /// In en, this message translates to:
  /// **'Brand, model, area, or anything that helps a seller.'**
  String get findItDescriptionHint;

  /// No description provided for @findItDescriptionInvalid.
  ///
  /// In en, this message translates to:
  /// **'Add a description up to 5000 characters.'**
  String get findItDescriptionInvalid;

  /// No description provided for @findItCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get findItCategory;

  /// No description provided for @findItCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get findItCategoryRequired;

  /// No description provided for @findItSelectCategory.
  ///
  /// In en, this message translates to:
  /// **'Select a category'**
  String get findItSelectCategory;

  /// No description provided for @findItSubcategory.
  ///
  /// In en, this message translates to:
  /// **'Subcategory'**
  String get findItSubcategory;

  /// No description provided for @findItSubcategoryAny.
  ///
  /// In en, this message translates to:
  /// **'Any subcategory'**
  String get findItSubcategoryAny;

  /// No description provided for @findItImages.
  ///
  /// In en, this message translates to:
  /// **'Reference images'**
  String get findItImages;

  /// No description provided for @findItAddPhotos.
  ///
  /// In en, this message translates to:
  /// **'Add photos'**
  String get findItAddPhotos;

  /// No description provided for @findItTakePhoto.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get findItTakePhoto;

  /// No description provided for @findItRemoveImage.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get findItRemoveImage;

  /// No description provided for @findItImageLimit.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 10 images.'**
  String get findItImageLimit;

  /// No description provided for @findItSubmit.
  ///
  /// In en, this message translates to:
  /// **'Publish request'**
  String get findItSubmit;

  /// No description provided for @findItSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get findItSave;

  /// No description provided for @findItEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get findItEdit;

  /// No description provided for @findItClose.
  ///
  /// In en, this message translates to:
  /// **'Close request'**
  String get findItClose;

  /// No description provided for @findItCloseTitle.
  ///
  /// In en, this message translates to:
  /// **'Close this request?'**
  String get findItCloseTitle;

  /// No description provided for @findItCloseBody.
  ///
  /// In en, this message translates to:
  /// **'Sellers will no longer be able to send offers.'**
  String get findItCloseBody;

  /// No description provided for @findItCloseConfirm.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get findItCloseConfirm;

  /// No description provided for @findItCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get findItCancel;

  /// No description provided for @findItCreated.
  ///
  /// In en, this message translates to:
  /// **'Your request was published.'**
  String get findItCreated;

  /// No description provided for @findItUpdated.
  ///
  /// In en, this message translates to:
  /// **'Your request was updated.'**
  String get findItUpdated;

  /// No description provided for @findItClosedDone.
  ///
  /// In en, this message translates to:
  /// **'The request was closed.'**
  String get findItClosedDone;

  /// No description provided for @findItOffers.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get findItOffers;

  /// No description provided for @findItOffersEmpty.
  ///
  /// In en, this message translates to:
  /// **'No offers yet.'**
  String get findItOffersEmpty;

  /// No description provided for @findItOfferPrice.
  ///
  /// In en, this message translates to:
  /// **'Price (KWD)'**
  String get findItOfferPrice;

  /// No description provided for @findItOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Offer title'**
  String get findItOfferTitle;

  /// No description provided for @findItOfferDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get findItOfferDescription;

  /// No description provided for @findItOfferMessage.
  ///
  /// In en, this message translates to:
  /// **'Message to the buyer'**
  String get findItOfferMessage;

  /// No description provided for @findItOfferListing.
  ///
  /// In en, this message translates to:
  /// **'Attach one of your ads'**
  String get findItOfferListing;

  /// No description provided for @findItOfferListingNone.
  ///
  /// In en, this message translates to:
  /// **'No ad attached'**
  String get findItOfferListingNone;

  /// No description provided for @findItOfferSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send offer'**
  String get findItOfferSubmit;

  /// No description provided for @findItOfferSent.
  ///
  /// In en, this message translates to:
  /// **'Your offer was sent.'**
  String get findItOfferSent;

  /// No description provided for @findItMakeOffer.
  ///
  /// In en, this message translates to:
  /// **'Make an offer'**
  String get findItMakeOffer;

  /// No description provided for @findItAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get findItAccept;

  /// No description provided for @findItReject.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get findItReject;

  /// No description provided for @findItWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get findItWithdraw;

  /// No description provided for @findItAcceptTitle.
  ///
  /// In en, this message translates to:
  /// **'Accept this offer?'**
  String get findItAcceptTitle;

  /// No description provided for @findItRejectTitle.
  ///
  /// In en, this message translates to:
  /// **'Decline this offer?'**
  String get findItRejectTitle;

  /// No description provided for @findItWithdrawTitle.
  ///
  /// In en, this message translates to:
  /// **'Withdraw this offer?'**
  String get findItWithdrawTitle;

  /// No description provided for @findItOfferAccepted.
  ///
  /// In en, this message translates to:
  /// **'The offer was accepted.'**
  String get findItOfferAccepted;

  /// No description provided for @findItOfferRejected.
  ///
  /// In en, this message translates to:
  /// **'The offer was declined.'**
  String get findItOfferRejected;

  /// No description provided for @findItOfferWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The offer was withdrawn.'**
  String get findItOfferWithdrawn;

  /// No description provided for @findItContactSeller.
  ///
  /// In en, this message translates to:
  /// **'Contact seller'**
  String get findItContactSeller;

  /// No description provided for @findItContactBuyer.
  ///
  /// In en, this message translates to:
  /// **'Contact buyer'**
  String get findItContactBuyer;

  /// No description provided for @findItCompare.
  ///
  /// In en, this message translates to:
  /// **'Compare offers'**
  String get findItCompare;

  /// No description provided for @findItCompareEmpty.
  ///
  /// In en, this message translates to:
  /// **'Add at least two offers to compare them.'**
  String get findItCompareEmpty;

  /// No description provided for @findItCompareTitle.
  ///
  /// In en, this message translates to:
  /// **'Compare offers'**
  String get findItCompareTitle;

  /// No description provided for @findItRequestNumber.
  ///
  /// In en, this message translates to:
  /// **'Request #{number}'**
  String findItRequestNumber(String number);

  /// No description provided for @findItSeller.
  ///
  /// In en, this message translates to:
  /// **'Seller'**
  String get findItSeller;

  /// No description provided for @findItUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Find It For Me is not available in this build.'**
  String get findItUnavailable;

  /// No description provided for @findItSignInRequired.
  ///
  /// In en, this message translates to:
  /// **'Sign in to use Find It For Me.'**
  String get findItSignInRequired;

  /// No description provided for @findItAuthMessage.
  ///
  /// In en, this message translates to:
  /// **'Sign in to post a request or answer one that matches your ads.'**
  String get findItAuthMessage;

  /// No description provided for @findItInvalidRequest.
  ///
  /// In en, this message translates to:
  /// **'Check the request and try again.'**
  String get findItInvalidRequest;

  /// No description provided for @findItInvalidBudget.
  ///
  /// In en, this message translates to:
  /// **'Enter a budget from 0.000 to 999999999.999 KWD.'**
  String get findItInvalidBudget;

  /// No description provided for @findItInvalidPrice.
  ///
  /// In en, this message translates to:
  /// **'Enter a price from 0.000 to 999999999.999 KWD.'**
  String get findItInvalidPrice;

  /// No description provided for @findItInvalidExpires.
  ///
  /// In en, this message translates to:
  /// **'Choose an expiration time in the future.'**
  String get findItInvalidExpires;

  /// No description provided for @findItInvalidCategory.
  ///
  /// In en, this message translates to:
  /// **'That category cannot be used.'**
  String get findItInvalidCategory;

  /// No description provided for @findItInvalidListing.
  ///
  /// In en, this message translates to:
  /// **'That ad cannot be attached.'**
  String get findItInvalidListing;

  /// No description provided for @findItRequestClosed.
  ///
  /// In en, this message translates to:
  /// **'This request is closed.'**
  String get findItRequestClosed;

  /// No description provided for @findItRequestExpired.
  ///
  /// In en, this message translates to:
  /// **'This request has expired.'**
  String get findItRequestExpired;

  /// No description provided for @findItNotFound.
  ///
  /// In en, this message translates to:
  /// **'This request could not be found.'**
  String get findItNotFound;

  /// No description provided for @findItNotEligible.
  ///
  /// In en, this message translates to:
  /// **'You need a live ad in this category before you can offer.'**
  String get findItNotEligible;

  /// No description provided for @findItOwnRequest.
  ///
  /// In en, this message translates to:
  /// **'You cannot offer on your own request.'**
  String get findItOwnRequest;

  /// No description provided for @findItOfferPending.
  ///
  /// In en, this message translates to:
  /// **'You already have a pending offer on this request.'**
  String get findItOfferPending;

  /// No description provided for @findItOfferTitleInvalid.
  ///
  /// In en, this message translates to:
  /// **'Use 3 to 120 characters, or attach an ad.'**
  String get findItOfferTitleInvalid;

  /// No description provided for @findItPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a price in KWD.'**
  String get findItPriceRequired;

  /// No description provided for @findItImageRejected.
  ///
  /// In en, this message translates to:
  /// **'One of the images could not be saved.'**
  String get findItImageRejected;

  /// No description provided for @findItRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get findItRateLimited;

  /// No description provided for @findItBlocked.
  ///
  /// In en, this message translates to:
  /// **'Messaging is blocked between these accounts.'**
  String get findItBlocked;

  /// No description provided for @findItNetwork.
  ///
  /// In en, this message translates to:
  /// **'Check your connection and try again.'**
  String get findItNetwork;

  /// No description provided for @findItUnknown.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Try again.'**
  String get findItUnknown;

  /// No description provided for @findItRestricted.
  ///
  /// In en, this message translates to:
  /// **'Your account cannot post or offer right now.'**
  String get findItRestricted;

  /// No description provided for @findItServerMissing.
  ///
  /// In en, this message translates to:
  /// **'Find It For Me is not available on the server yet.'**
  String get findItServerMissing;

  /// No description provided for @categoryDigitalStores.
  ///
  /// In en, this message translates to:
  /// **'Digital Stores'**
  String get categoryDigitalStores;

  /// No description provided for @storeDirectoryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No published stores yet.'**
  String get storeDirectoryEmpty;

  /// No description provided for @storeSearch.
  ///
  /// In en, this message translates to:
  /// **'Search this store'**
  String get storeSearch;

  /// No description provided for @storeClosed.
  ///
  /// In en, this message translates to:
  /// **'Closed'**
  String get storeClosed;

  /// No description provided for @storeOpen.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get storeOpen;

  /// No description provided for @storeContact.
  ///
  /// In en, this message translates to:
  /// **'Contact the store'**
  String get storeContact;

  /// No description provided for @storeFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured'**
  String get storeFeatured;

  /// No description provided for @storeNewArrivals.
  ///
  /// In en, this message translates to:
  /// **'New arrivals'**
  String get storeNewArrivals;

  /// No description provided for @storeCurrentOffers.
  ///
  /// In en, this message translates to:
  /// **'Current offers'**
  String get storeCurrentOffers;

  /// No description provided for @storeAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get storeAll;

  /// No description provided for @storeUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get storeUnavailable;

  /// No description provided for @storeRequest.
  ///
  /// In en, this message translates to:
  /// **'Send a purchase request'**
  String get storeRequest;

  /// No description provided for @storeRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent. ALSOOR did not collect payment.'**
  String get storeRequestSent;

  /// No description provided for @storePaymentNotice.
  ///
  /// In en, this message translates to:
  /// **'This is a purchase request. ALSOOR does not collect payment.'**
  String get storePaymentNotice;

  /// No description provided for @storePending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get storePending;

  /// No description provided for @storeConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get storeConfirmed;

  /// No description provided for @storeCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get storeCancelled;

  /// No description provided for @storeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get storeCompleted;

  /// No description provided for @storeDashboard.
  ///
  /// In en, this message translates to:
  /// **'Store dashboard'**
  String get storeDashboard;

  /// No description provided for @storeTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Store type'**
  String get storeTypeLabel;

  /// No description provided for @storeTypeInternal.
  ///
  /// In en, this message translates to:
  /// **'In-app store'**
  String get storeTypeInternal;

  /// No description provided for @storeTypeExternal.
  ///
  /// In en, this message translates to:
  /// **'External website store'**
  String get storeTypeExternal;

  /// No description provided for @storeWebsiteUrl.
  ///
  /// In en, this message translates to:
  /// **'Store website URL'**
  String get storeWebsiteUrl;

  /// No description provided for @storeWebsiteInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a public HTTPS website address.'**
  String get storeWebsiteInvalid;

  /// No description provided for @storeLogoInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG, or WebP logo under 8 MB.'**
  String get storeLogoInvalid;

  /// No description provided for @storeNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a store name between 2 and 80 characters.'**
  String get storeNameInvalid;

  /// No description provided for @storePublished.
  ///
  /// In en, this message translates to:
  /// **'Published'**
  String get storePublished;

  /// No description provided for @storeHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get storeHidden;

  /// No description provided for @storeStatusLabel.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get storeStatusLabel;

  /// No description provided for @storeDisplayOrder.
  ///
  /// In en, this message translates to:
  /// **'Display order'**
  String get storeDisplayOrder;

  /// No description provided for @storeLogoRequired.
  ///
  /// In en, this message translates to:
  /// **'A store logo is required.'**
  String get storeLogoRequired;

  /// No description provided for @storeRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get storeRetry;

  /// No description provided for @storeRemoveDirectory.
  ///
  /// In en, this message translates to:
  /// **'Remove from directory'**
  String get storeRemoveDirectory;

  /// No description provided for @storeDeletePermanent.
  ///
  /// In en, this message translates to:
  /// **'Delete store'**
  String get storeDeletePermanent;

  /// No description provided for @storeDeletePermanentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete this store permanently'**
  String get storeDeletePermanentTitle;

  /// No description provided for @storeDeletePermanentBody.
  ///
  /// In en, this message translates to:
  /// **'Delete this store permanently? This cannot be undone.'**
  String get storeDeletePermanentBody;

  /// No description provided for @storeDeletePermanentConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get storeDeletePermanentConfirm;

  /// No description provided for @storeLogoCropTitle.
  ///
  /// In en, this message translates to:
  /// **'Crop the logo'**
  String get storeLogoCropTitle;

  /// No description provided for @storeLogoUseOriginal.
  ///
  /// In en, this message translates to:
  /// **'Use the photo'**
  String get storeLogoUseOriginal;

  /// No description provided for @storeLogoCrop.
  ///
  /// In en, this message translates to:
  /// **'Crop photo'**
  String get storeLogoCrop;

  /// No description provided for @storeWebsiteMissing.
  ///
  /// In en, this message translates to:
  /// **'This store does not have a website address yet.'**
  String get storeWebsiteMissing;

  /// No description provided for @storeVisitWebsite.
  ///
  /// In en, this message translates to:
  /// **'Visit website'**
  String get storeVisitWebsite;

  /// No description provided for @storeExternalNote.
  ///
  /// In en, this message translates to:
  /// **'This store opens on the merchant\'s website.'**
  String get storeExternalNote;

  /// No description provided for @storeCompletedNotRevenue.
  ///
  /// In en, this message translates to:
  /// **'Completed requests are not collected revenue.'**
  String get storeCompletedNotRevenue;

  /// No description provided for @storeWebsiteVisitsNotTracked.
  ///
  /// In en, this message translates to:
  /// **'Visits to the merchant\'s website are not measured here.'**
  String get storeWebsiteVisitsNotTracked;

  /// No description provided for @storeOwnershipRetry.
  ///
  /// In en, this message translates to:
  /// **'Couldn\'t check store ownership. Try again.'**
  String get storeOwnershipRetry;

  /// No description provided for @storeSlug.
  ///
  /// In en, this message translates to:
  /// **'Store link'**
  String get storeSlug;

  /// No description provided for @storeNoStore.
  ///
  /// In en, this message translates to:
  /// **'An administrator creates your store. Branding and products are ready as soon as it is assigned.'**
  String get storeNoStore;

  /// No description provided for @storeInventory.
  ///
  /// In en, this message translates to:
  /// **'Inventory'**
  String get storeInventory;

  /// No description provided for @storeOrders.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get storeOrders;

  /// No description provided for @storePromotions.
  ///
  /// In en, this message translates to:
  /// **'Offers'**
  String get storePromotions;

  /// No description provided for @storeAnalytics.
  ///
  /// In en, this message translates to:
  /// **'Activity'**
  String get storeAnalytics;

  /// No description provided for @storeBranding.
  ///
  /// In en, this message translates to:
  /// **'Branding'**
  String get storeBranding;

  /// No description provided for @storeSettings.
  ///
  /// In en, this message translates to:
  /// **'Store settings'**
  String get storeSettings;

  /// No description provided for @storeAddProduct.
  ///
  /// In en, this message translates to:
  /// **'Add product'**
  String get storeAddProduct;

  /// No description provided for @storeSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get storeSave;

  /// No description provided for @storeCreated.
  ///
  /// In en, this message translates to:
  /// **'Store created successfully'**
  String get storeCreated;

  /// No description provided for @storeUpdated.
  ///
  /// In en, this message translates to:
  /// **'Store updated successfully'**
  String get storeUpdated;

  /// No description provided for @storePrice.
  ///
  /// In en, this message translates to:
  /// **'Price in KWD'**
  String get storePrice;

  /// No description provided for @storeStock.
  ///
  /// In en, this message translates to:
  /// **'Stock'**
  String get storeStock;

  /// No description provided for @storeVariants.
  ///
  /// In en, this message translates to:
  /// **'Variants, one name and stock per line'**
  String get storeVariants;

  /// No description provided for @storeBanner.
  ///
  /// In en, this message translates to:
  /// **'Banner'**
  String get storeBanner;

  /// No description provided for @storeLogo.
  ///
  /// In en, this message translates to:
  /// **'Logo'**
  String get storeLogo;

  /// No description provided for @storeTheme.
  ///
  /// In en, this message translates to:
  /// **'Theme color'**
  String get storeTheme;

  /// No description provided for @storeName.
  ///
  /// In en, this message translates to:
  /// **'Store name'**
  String get storeName;

  /// No description provided for @storeDescription.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get storeDescription;

  /// No description provided for @storePreview.
  ///
  /// In en, this message translates to:
  /// **'Preview storefront'**
  String get storePreview;

  /// No description provided for @storeCrop.
  ///
  /// In en, this message translates to:
  /// **'Use this crop'**
  String get storeCrop;

  /// No description provided for @storePhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get storePhone;

  /// No description provided for @storeEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get storeEmail;

  /// No description provided for @storeAvailability.
  ///
  /// In en, this message translates to:
  /// **'Accepting requests'**
  String get storeAvailability;

  /// No description provided for @storeViews.
  ///
  /// In en, this message translates to:
  /// **'Product views'**
  String get storeViews;

  /// No description provided for @storeCompletedValue.
  ///
  /// In en, this message translates to:
  /// **'Completed request value'**
  String get storeCompletedValue;

  /// No description provided for @storeNoPayment.
  ///
  /// In en, this message translates to:
  /// **'No payment was collected.'**
  String get storeNoPayment;

  /// No description provided for @storeEmptyProducts.
  ///
  /// In en, this message translates to:
  /// **'No products yet.'**
  String get storeEmptyProducts;

  /// No description provided for @storeEmptyOrders.
  ///
  /// In en, this message translates to:
  /// **'No requests yet.'**
  String get storeEmptyOrders;

  /// No description provided for @storeEmptyOffers.
  ///
  /// In en, this message translates to:
  /// **'No current offers.'**
  String get storeEmptyOffers;

  /// No description provided for @storeAdminTitle.
  ///
  /// In en, this message translates to:
  /// **'Digital stores'**
  String get storeAdminTitle;

  /// No description provided for @storeOwnerId.
  ///
  /// In en, this message translates to:
  /// **'Owner account id'**
  String get storeOwnerId;

  /// No description provided for @storeProvision.
  ///
  /// In en, this message translates to:
  /// **'Create store'**
  String get storeProvision;

  /// No description provided for @storeProvisioned.
  ///
  /// In en, this message translates to:
  /// **'Store created.'**
  String get storeProvisioned;

  /// No description provided for @storeAlreadyProvisioned.
  ///
  /// In en, this message translates to:
  /// **'This account already has a store.'**
  String get storeAlreadyProvisioned;

  /// No description provided for @storeSuspend.
  ///
  /// In en, this message translates to:
  /// **'Suspend'**
  String get storeSuspend;

  /// No description provided for @storeActivate.
  ///
  /// In en, this message translates to:
  /// **'Activate'**
  String get storeActivate;

  /// No description provided for @storeDeactivate.
  ///
  /// In en, this message translates to:
  /// **'Deactivate'**
  String get storeDeactivate;

  /// No description provided for @storeAssign.
  ///
  /// In en, this message translates to:
  /// **'Assign owner'**
  String get storeAssign;

  /// No description provided for @storeReports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get storeReports;

  /// No description provided for @storeAudit.
  ///
  /// In en, this message translates to:
  /// **'Activity log'**
  String get storeAudit;

  /// No description provided for @storeArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive'**
  String get storeArchive;

  /// No description provided for @storeDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get storeDelete;

  /// No description provided for @storeFeature.
  ///
  /// In en, this message translates to:
  /// **'Feature'**
  String get storeFeature;

  /// No description provided for @storeQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get storeQuantity;

  /// No description provided for @storeNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get storeNote;

  /// No description provided for @storeOutOfStock.
  ///
  /// In en, this message translates to:
  /// **'Out of stock'**
  String get storeOutOfStock;

  /// No description provided for @storeFailure.
  ///
  /// In en, this message translates to:
  /// **'Could not complete that. Try again.'**
  String get storeFailure;

  /// No description provided for @storeRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Try again later.'**
  String get storeRateLimited;

  /// No description provided for @storeOwnOrder.
  ///
  /// In en, this message translates to:
  /// **'You cannot request a product from your own store.'**
  String get storeOwnOrder;

  /// No description provided for @storeInsufficient.
  ///
  /// In en, this message translates to:
  /// **'Not enough stock.'**
  String get storeInsufficient;

  /// No description provided for @storeBulk.
  ///
  /// In en, this message translates to:
  /// **'Apply to selected'**
  String get storeBulk;

  /// No description provided for @storeCollection.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get storeCollection;

  /// No description provided for @storeAddOffer.
  ///
  /// In en, this message translates to:
  /// **'Add offer'**
  String get storeAddOffer;

  /// No description provided for @storeOfferPercent.
  ///
  /// In en, this message translates to:
  /// **'Percentage discount'**
  String get storeOfferPercent;

  /// No description provided for @storeOfferFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed discount'**
  String get storeOfferFixed;

  /// No description provided for @storeOfferLimited.
  ///
  /// In en, this message translates to:
  /// **'Limited-time offer'**
  String get storeOfferLimited;

  /// No description provided for @storeOfferFeatured.
  ///
  /// In en, this message translates to:
  /// **'Featured campaign'**
  String get storeOfferFeatured;

  /// No description provided for @storeOfferNew.
  ///
  /// In en, this message translates to:
  /// **'New arrival promotion'**
  String get storeOfferNew;

  /// No description provided for @storeOfferSeasonal.
  ///
  /// In en, this message translates to:
  /// **'Seasonal sale'**
  String get storeOfferSeasonal;

  /// No description provided for @storeExpiredHidden.
  ///
  /// In en, this message translates to:
  /// **'Expired offers stay off the storefront.'**
  String get storeExpiredHidden;

  /// No description provided for @storeReport.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get storeReport;

  /// No description provided for @storeMedia.
  ///
  /// In en, this message translates to:
  /// **'Photos and video'**
  String get storeMedia;

  /// No description provided for @storeProductsLabel.
  ///
  /// In en, this message translates to:
  /// **'Products'**
  String get storeProductsLabel;

  /// No description provided for @signupBaselineTitle.
  ///
  /// In en, this message translates to:
  /// **'User Count'**
  String get signupBaselineTitle;

  /// No description provided for @signupBaselineCaption.
  ///
  /// In en, this message translates to:
  /// **'This starting figure is an administrative baseline, not a verified user count.'**
  String get signupBaselineCaption;

  /// No description provided for @signupBaselineAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} Flutter accounts added after verification'**
  String signupBaselineAdded(int count);

  /// No description provided for @signupBaselineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The counter is not available yet.'**
  String get signupBaselineUnavailable;

  /// No description provided for @adminGeneratedListings.
  ///
  /// In en, this message translates to:
  /// **'إدارة الإعلانات المنشأة'**
  String get adminGeneratedListings;

  /// No description provided for @generatedListingsIntro.
  ///
  /// In en, this message translates to:
  /// **'These records are samples. They are not advertisements for items that are available for sale, and they do not represent a merchant. They have no photos and no in-app chat. Each active leaf subcategory receives 600 samples. Deletion removes only these generated records.'**
  String get generatedListingsIntro;

  /// No description provided for @generatedListingsCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get generatedListingsCategory;

  /// No description provided for @generatedListingsAll.
  ///
  /// In en, this message translates to:
  /// **'All generated listings'**
  String get generatedListingsAll;

  /// No description provided for @generatedListingsSearch.
  ///
  /// In en, this message translates to:
  /// **'Search titles'**
  String get generatedListingsSearch;

  /// No description provided for @generatedListingsGenerate.
  ///
  /// In en, this message translates to:
  /// **'Generate 600 samples'**
  String get generatedListingsGenerate;

  /// No description provided for @generatedListingsGenerateAll.
  ///
  /// In en, this message translates to:
  /// **'Create all listings'**
  String get generatedListingsGenerateAll;

  /// No description provided for @generatedListingsAllProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} categories'**
  String generatedListingsAllProgress(int done, int total);

  /// No description provided for @generatedListingsAuthorize.
  ///
  /// In en, this message translates to:
  /// **'Authorize my saved number'**
  String get generatedListingsAuthorize;

  /// No description provided for @generatedListingsPoolReady.
  ///
  /// In en, this message translates to:
  /// **'An authorized contact number is ready.'**
  String get generatedListingsPoolReady;

  /// No description provided for @generatedListingsPoolMissing.
  ///
  /// In en, this message translates to:
  /// **'Save your own GCC number in account settings, then authorize it. No number is invented.'**
  String get generatedListingsPoolMissing;

  /// No description provided for @generatedListingsTotal.
  ///
  /// In en, this message translates to:
  /// **'{count} generated listings'**
  String generatedListingsTotal(int count);

  /// No description provided for @generatedListingsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No generated listings match this filter.'**
  String get generatedListingsEmpty;

  /// No description provided for @generatedListingsSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get generatedListingsSelectAll;

  /// No description provided for @generatedListingsDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected'**
  String get generatedListingsDeleteSelected;

  /// No description provided for @generatedListingsDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all generated listings'**
  String get generatedListingsDeleteAll;

  /// No description provided for @generatedListingsConfirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} generated listings? Genuine advertisements stay.'**
  String generatedListingsConfirmDelete(int count);

  /// No description provided for @generatedListingsConfirmDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete every generated listing in this filter? Genuine advertisements stay.'**
  String get generatedListingsConfirmDeleteAll;

  /// No description provided for @generatedListingsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get generatedListingsConfirm;

  /// No description provided for @generatedListingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get generatedListingsCancel;

  /// No description provided for @generatedListingsCreated.
  ///
  /// In en, this message translates to:
  /// **'Created {created}. This category now has {total} generated listings.'**
  String generatedListingsCreated(int created, int total);

  /// No description provided for @generatedListingsDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted {count} generated listings.'**
  String generatedListingsDeleted(int count);

  /// No description provided for @generatedListingsAuthorized.
  ///
  /// In en, this message translates to:
  /// **'Your saved number is authorized for sample listings.'**
  String get generatedListingsAuthorized;

  /// No description provided for @generatedListingsFailed.
  ///
  /// In en, this message translates to:
  /// **'That could not be completed.'**
  String get generatedListingsFailed;

  /// No description provided for @generatedListingsMigration.
  ///
  /// In en, this message translates to:
  /// **'Apply the signup counter and sample listing migration before using this section.'**
  String get generatedListingsMigration;

  /// No description provided for @generatedListingsNotOwned.
  ///
  /// In en, this message translates to:
  /// **'That number is not your saved contact number.'**
  String get generatedListingsNotOwned;

  /// No description provided for @generatedListingsProtected.
  ///
  /// In en, this message translates to:
  /// **'Only generated listings can be deleted here.'**
  String get generatedListingsProtected;

  /// No description provided for @generatedListingsCategoryRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose one main category before generating.'**
  String get generatedListingsCategoryRequired;

  /// No description provided for @generatedListingsHasMedia.
  ///
  /// In en, this message translates to:
  /// **'Has media'**
  String get generatedListingsHasMedia;

  /// No description provided for @generatedListingsChatOn.
  ///
  /// In en, this message translates to:
  /// **'Chat enabled'**
  String get generatedListingsChatOn;

  /// No description provided for @sampleListingBadge.
  ///
  /// In en, this message translates to:
  /// **'Sample listing'**
  String get sampleListingBadge;

  /// No description provided for @pinOfferTitle.
  ///
  /// In en, this message translates to:
  /// **'Pin your listing'**
  String get pinOfferTitle;

  /// No description provided for @pinOfferBody.
  ///
  /// In en, this message translates to:
  /// **'Your listing appears in the pinned section on the home page for the period you choose.'**
  String get pinOfferBody;

  /// No description provided for @pinOfferPay.
  ///
  /// In en, this message translates to:
  /// **'Payment Coming Soon'**
  String get pinOfferPay;

  /// No description provided for @pinOfferSkip.
  ///
  /// In en, this message translates to:
  /// **'No, Thanks'**
  String get pinOfferSkip;

  /// No description provided for @pinOfferLater.
  ///
  /// In en, this message translates to:
  /// **'Pin listing'**
  String get pinOfferLater;

  /// No description provided for @pinOfferPinned.
  ///
  /// In en, this message translates to:
  /// **'Your listing is pinned.'**
  String get pinOfferPinned;

  /// No description provided for @pinOfferDraftKept.
  ///
  /// In en, this message translates to:
  /// **'Payment was not completed. The listing was not pinned.'**
  String get pinOfferDraftKept;

  /// No description provided for @pinOfferUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Apple payment is not available right now. The listing was not pinned.'**
  String get pinOfferUnavailable;

  /// No description provided for @pinOfferIos.
  ///
  /// In en, this message translates to:
  /// **'Pin purchases are completed in the ALSOOR SALE app on iPhone after Apple confirms the payment.'**
  String get pinOfferIos;

  /// No description provided for @pinOfferDays.
  ///
  /// In en, this message translates to:
  /// **'days'**
  String get pinOfferDays;

  /// No description provided for @pinOfferOff.
  ///
  /// In en, this message translates to:
  /// **'OFF'**
  String get pinOfferOff;

  /// No description provided for @adminFullscreenAds.
  ///
  /// In en, this message translates to:
  /// **'Full-Screen Ads'**
  String get adminFullscreenAds;

  /// No description provided for @adminFullscreenAdAdd.
  ///
  /// In en, this message translates to:
  /// **'New campaign'**
  String get adminFullscreenAdAdd;

  /// No description provided for @adminFullscreenAdEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit campaign'**
  String get adminFullscreenAdEdit;

  /// No description provided for @adminFullscreenAdTitle.
  ///
  /// In en, this message translates to:
  /// **'Campaign name'**
  String get adminFullscreenAdTitle;

  /// No description provided for @adminFullscreenAdSize.
  ///
  /// In en, this message translates to:
  /// **'Recommended size: 1080 × 1920 px, 9:16'**
  String get adminFullscreenAdSize;

  /// No description provided for @adminFullscreenAdImage.
  ///
  /// In en, this message translates to:
  /// **'Advertising image'**
  String get adminFullscreenAdImage;

  /// No description provided for @adminFullscreenAdUrl.
  ///
  /// In en, this message translates to:
  /// **'Destination URL (optional)'**
  String get adminFullscreenAdUrl;

  /// No description provided for @adminFullscreenAdPriority.
  ///
  /// In en, this message translates to:
  /// **'Display priority'**
  String get adminFullscreenAdPriority;

  /// No description provided for @adminFullscreenAdFrequency.
  ///
  /// In en, this message translates to:
  /// **'Display frequency'**
  String get adminFullscreenAdFrequency;

  /// No description provided for @adminFullscreenAdSession.
  ///
  /// In en, this message translates to:
  /// **'Once per session'**
  String get adminFullscreenAdSession;

  /// No description provided for @adminFullscreenAdDaily.
  ///
  /// In en, this message translates to:
  /// **'Once per day'**
  String get adminFullscreenAdDaily;

  /// No description provided for @adminFullscreenAdEnabled.
  ///
  /// In en, this message translates to:
  /// **'Enabled'**
  String get adminFullscreenAdEnabled;

  /// No description provided for @adminFullscreenAdOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get adminFullscreenAdOff;

  /// No description provided for @adminFullscreenAdImpressions.
  ///
  /// In en, this message translates to:
  /// **'Impressions'**
  String get adminFullscreenAdImpressions;

  /// No description provided for @adminFullscreenAdClicks.
  ///
  /// In en, this message translates to:
  /// **'Clicks'**
  String get adminFullscreenAdClicks;

  /// No description provided for @adminFullscreenAdDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete campaign'**
  String get adminFullscreenAdDelete;

  /// No description provided for @adminFullscreenAdEmpty.
  ///
  /// In en, this message translates to:
  /// **'No campaigns yet.'**
  String get adminFullscreenAdEmpty;

  /// No description provided for @adminFullscreenAdSaved.
  ///
  /// In en, this message translates to:
  /// **'Campaign saved.'**
  String get adminFullscreenAdSaved;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
