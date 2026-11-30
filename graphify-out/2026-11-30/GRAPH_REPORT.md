# Graph Report - TrustedRoomie  (2026-11-27)

## Corpus Check
- 237 files · ~56,964 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 23 file(s) not represented in the graph (top: .ttf 13, (none) 2, .plist 2)

## Summary
- 1752 nodes · 3751 edges · 173 communities (89 shown, 84 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 371 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `5b0a6710`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- String
- AuthRepository
- PermissionManager
- ProfileViewModel
- RoomieTask
- StarRatingBar
- Font Assets & Definitions
- HomeRoute
- ListingReviewCard
- Typography & Font Tokens
- Input
- BottomSheetRoute
- CodingKeys
- SwitchItem
- DeleteListingBottomSheet
- BaseBottomSheet
- ToggleChip
- PaymentPaymentsItem
- SupabaseProvider
- PublishAddSection
- HomeTabItem
- BaseListingCardSection
- Chip
- NotificationItemCard
- ChatMessageBox
- BottomCTAButton
- ChatTenantConversationCard
- GreenCTAButton
- DropdownInput
- ExploreList
- .body
- RoomieSectionHeader
- BeigeButton
- RoundCheckBox
- String
- SelectedFile
- Color
- MonthlyPaymentItem
- NotifyPaymentBottomSheet
- ScreenConfig
- SharedPaymentBottomSheet
- DocumentPickerRepresentable
- Equatable
- BaseCard
- PlannerDestination
- CancellableHolder
- .body
- LocalizedText
- ViewModifier
- PasswordRecoveryConfirmationScreen
- NetworkError
- User
- UserRole
- LocationRepository
- ProfileEmptyState
- StartupViewModel
- HomeScaffold
- BaseGreenCard
- ProfileSessionStartedState
- ScreenTopBar
- LocationError
- PermissionStatus
- PermissionType
- PasswordRecoveryScreen
- LogoutBottomSheet
- CaseIterable
- DefaultButton
- UpdateRentBottomSheet
- PermissionManagerProtocol
- PublishCurrentAddress
- Sendable
- View
- BaseListingCardSection
- NavigationRouter
- ListingCardItem
- LocationService
- L10n
- View
- HomeNavigationBar
- ListingInfoSection
- Listing
- LocationModel
- BasicText
- BaseSimpleButton
- .body
- CardBackground
- PublishAddPaymentSection
- RateItem
- NotifyLeaveBottomSheet
- PublishRules
- InlineNavigationTitleModifier
- SwiftUI
- .body
- NavigationRouter
- SettingsRoute
- PublishAdd
- PublishAmenities
- PublishNearbyPlaces
- .body
- SettingOptionItem
- PermissionExplanationDialog
- SettingsRedirectAlert
- Identifiable
- HomeTabsTenantLeaseholder
- ProfileIsTenantInAddress
- MapView
- PaymentRoomieItem
- SupabaseState
- BaseScaffold
- PublishButton
- ListingClosePlacesCard
- ProfileScreen
- .navigate
- ViewModifier
- ChatTenantConversationCard
- MapListingCard
- PrivacyScreen
- ExploreMap
- ManageListingScreen
- SettingsScreen
- ListingPhotoSection
- ProfileCurrentAddress
- ListingCreateEditScreen
- .signUp

## God Nodes (most connected - your core abstractions)
1. `NavigationRouter` - 157 edges
2. `LocalizedText` - 70 edges
3. `PermissionManager` - 35 edges
4. `PermissionStatus` - 31 edges
5. `BaseCard` - 31 edges
6. `Input` - 27 edges
7. `ProfileViewModel` - 26 edges
8. `InputFormat` - 25 edges
9. `SelectedFile` - 25 edges
10. `PermissionType` - 23 edges

## Surprising Connections (you probably didn't know these)
- `.body` --calls--> `BaseCard`  [INFERRED]
  TrustedRoomie/UI/Base/BaseListingCardSection.swift → TrustedRoomie/UI/Components/Common/BaseCard.swift
- `.body` --calls--> `GreenCTAButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/NotifyPaymentBottomSheet.swift → TrustedRoomie/UI/Base/GreenCTAButton.swift
- `.body` --calls--> `BaseSimpleButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/LogoutBottomSheet.swift → TrustedRoomie/UI/Components/Common/BaseSimpleButton.swift
- `.body` --calls--> `BaseSimpleButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/NotifyLeaveBottomSheet.swift → TrustedRoomie/UI/Components/Common/BaseSimpleButton.swift
- `.body` --calls--> `Chip`  [INFERRED]
  TrustedRoomie/UI/Components/Payments/Items/PaymentRoomieItem.swift → TrustedRoomie/UI/Components/Common/Chip.swift

## Import Cycles
- None detected.

## Communities (173 total, 84 thin omitted)

### Community 0 - "String"
Cohesion: 0.29
Nodes (6): ApartmentHistoryItem, .id, ApartmentItem, .body, ProfileHistory, .body

### Community 1 - "AuthRepository"
Cohesion: 0.29
Nodes (5): AuthRepository, LoginScreen, .body, .body, OnboardingViewModel

### Community 3 - "ProfileViewModel"
Cohesion: 0.11
Nodes (8): EmergencyContact, ProfileUIState, ProfileViewModel, .emergencyContact, .errorMessage, .initials, .isLoading, .user

### Community 4 - "RoomieTask"
Cohesion: 0.17
Nodes (4): RoomieTask, NetworkService, NetworkServiceProtocol, ContentViewModel

### Community 5 - "StarRatingBar"
Cohesion: 0.29
Nodes (3): StarRatingBar, .body, .displayText

### Community 7 - "Font Assets & Definitions"
Cohesion: 0.10
Nodes (21): AppFont, DMSans, extraBold, extraLight, light, medium, .name, regular (+13 more)

### Community 8 - "HomeRoute"
Cohesion: 0.19
Nodes (11): HomeRoute, Home, .id, LeaveRequest, ListingDetails, Messages, NotificationRoute, ProfilePublishPlace (+3 more)

### Community 9 - "ListingReviewCard"
Cohesion: 0.21
Nodes (6): ListingPlaceReviews, .body, ListingReviewCard, .highlightedText, ListingTenantReview, .body

### Community 10 - "Typography & Font Tokens"
Cohesion: 0.11
Nodes (18): Font, RoomieFontTokens, RoomieTextStyle, bodyLarge, bodyMedium, displayLarge, displayMedium, .font (+10 more)

### Community 14 - "Input"
Cohesion: 0.06
Nodes (24): InputFormat, currency, customMask, .keyboardType, none, number, phone, FormattedText (+16 more)

### Community 15 - "BottomSheetRoute"
Cohesion: 0.14
Nodes (9): BottomSheetRoute, custom, deleteListing, .id, logout, notifyLeave, notifyPayment, sharedPayment (+1 more)

### Community 16 - "CodingKeys"
Cohesion: 0.05
Nodes (42): CodingKeys, createdAt, id, name, phone, relation, updatedAt, userId (+34 more)

### Community 17 - "SwitchItem"
Cohesion: 0.18
Nodes (5): SwitchItem, .body, .currentBinding, NotificationsScreen, .body

### Community 18 - "DeleteListingBottomSheet"
Cohesion: 0.29
Nodes (4): DeleteListingBottomSheet, .body, .currentBinding, DeleteListingBottomSheetContent

### Community 19 - "BaseBottomSheet"
Cohesion: 0.26
Nodes (3): BaseBottomSheet, .body, View

### Community 20 - "ToggleChip"
Cohesion: 0.10
Nodes (11): ToggleChip, .backgroundColor, .body, .currentBinding, .selectedValue, .textColor, FlowLayout, LeaveRequest (+3 more)

### Community 21 - "PaymentPaymentsItem"
Cohesion: 0.27
Nodes (4): PaymentPaymentsItem, .body, .titleFont, RoomiePaymentEntry

### Community 22 - "SupabaseProvider"
Cohesion: 0.08
Nodes (9): AuthRepositoryImpl, .sessionPublisher, AuthResult, error, success, SupabaseProvider, .state, .statePublisher (+1 more)

### Community 23 - "PublishAddSection"
Cohesion: 0.24
Nodes (3): PublishAddSection, .body, .currentItems

### Community 24 - "HomeTabItem"
Cohesion: 0.16
Nodes (15): HomeTabItem, HomeTabsRegistered, chats, explore, .id, .item, notifications, profile (+7 more)

### Community 25 - "BaseListingCardSection"
Cohesion: 0.20
Nodes (6): ListingAmenitiesCard, .body, ListingRuleItem, .body, ListingRulesCard, .body

### Community 26 - "Chip"
Cohesion: 0.15
Nodes (12): Chip, .body, GlassChip, .body, GreenChip, .body, YellowChip, .body (+4 more)

### Community 27 - "NotificationItemCard"
Cohesion: 0.21
Nodes (6): NotificationItemCard, .body, NotificationsTab, .body, NotificationsTabContent, .body

### Community 28 - "ChatMessageBox"
Cohesion: 0.11
Nodes (11): ChatBalloonLeft, .balloonShape, .body, ChatBalloonRight, .balloonShape, .body, ChatMessageBox, .body (+3 more)

### Community 29 - "BottomCTAButton"
Cohesion: 0.27
Nodes (5): BottomCTAButton, .subtitleTextColor, .body, .body, .body

### Community 30 - "ChatTenantConversationCard"
Cohesion: 0.43
Nodes (3): ChatTab, .body, ChatTabContent

### Community 31 - "GreenCTAButton"
Cohesion: 0.24
Nodes (6): GreenCTAButton, .body, GreenCTAButtonStyle, RedCTAButton, .body, .body

### Community 32 - "DropdownInput"
Cohesion: 0.05
Nodes (34): DropdownOption, DropdownInput, .body, .currentOption, .floatingMenu, .resolvedErrorMessage, .shouldShowError, DropdownPreviewContainer (+26 more)

### Community 33 - "ExploreList"
Cohesion: 0.28
Nodes (4): ExploreList, ExploreTab, .body, ExploreTabViewModel

### Community 34 - ".body"
Cohesion: 0.25
Nodes (4): ProfileContactSection, ProfileReviewsSection, .body, .body

### Community 35 - "RoomieSectionHeader"
Cohesion: 0.16
Nodes (6): HomeTabHeader, .body, RoomieListItem, .body, RoomiesTab, .body

### Community 36 - "BeigeButton"
Cohesion: 0.28
Nodes (3): BeigeButton, .body, BeigeButtonStyle

### Community 37 - "RoundCheckBox"
Cohesion: 0.23
Nodes (6): RoundCheckBox, .body, .currentBgColor, .currentBinding, .currentBorderColor, .isChecked

### Community 38 - "String"
Cohesion: 0.17
Nodes (3): EmptyExampleView, String, InputRestriction

### Community 39 - "SelectedFile"
Cohesion: 0.05
Nodes (14): FilePickerMode, .defaultDocumentTypes, documents, photos, SelectedFile, .formattedSize, .isImage, FilePickerRepository (+6 more)

### Community 40 - "Color"
Cohesion: 0.18
Nodes (7): SendInviteBottomBar, LeaveRequestBottomBar, Color, .roomie, RoomieColorTokens, RoomieTheme, .colors

### Community 41 - "MonthlyPaymentItem"
Cohesion: 0.27
Nodes (6): ListingMonthlyPaymentCard, .body, ListingMonthlySectionItem, .body, MonthlyPaymentItem, .id

### Community 42 - "NotifyPaymentBottomSheet"
Cohesion: 0.29
Nodes (5): NotifyPaymentBottomSheet, .body, .currentBinding, NotifyPaymentBottomSheetContent, .body

### Community 44 - "SharedPaymentBottomSheet"
Cohesion: 0.29
Nodes (5): SharedPaymentBottomSheet, .body, .currentBinding, SharedPaymentBottomSheetContent, .body

### Community 46 - "Equatable"
Cohesion: 0.12
Nodes (14): UserSession, anonymous, authenticated, error, guest, loading, UiEvent, navigate (+6 more)

### Community 47 - "BaseCard"
Cohesion: 0.05
Nodes (22): BaseCard, .body, PublishAddMultipleText, .body, PublishAddText, .body, .currentBinding, PublishPhotoItems (+14 more)

### Community 48 - "PlannerDestination"
Cohesion: 0.16
Nodes (12): PaymentsDestination, .id, incidents, .label, services, PaymentsScreen, PlannerDestination, events (+4 more)

### Community 50 - ".body"
Cohesion: 0.24
Nodes (4): HomeGreenHeaderCard, .body, HomeTab, .body

### Community 51 - "LocalizedText"
Cohesion: 0.16
Nodes (6): LocalizedText, .text, LeavingRequestNotification, .body, RoomieSectionHeader, .body

### Community 52 - "ViewModifier"
Cohesion: 0.23
Nodes (6): .body, RoomieCardModifier, RoomieGlassCardModifier, RoomiePineButtonStyle, RoomiePrimaryButtonStyle, View

### Community 53 - "PasswordRecoveryConfirmationScreen"
Cohesion: 0.22
Nodes (5): PasswordRecoveryConfirmationScreen, .body, .message, SignInScreen, .body

### Community 54 - "NetworkError"
Cohesion: 0.14
Nodes (11): NetworkError, decodingError, .errorDescription, httpError, invalidResponse, invalidURL, unknown, SupabaseConfigError (+3 more)

### Community 56 - "User"
Cohesion: 0.12
Nodes (6): Supabase, User, SupabaseRepository, SupabaseRepositoryProtocol, UserUpdatePayload, HomeViewModel

### Community 57 - "UserRole"
Cohesion: 0.22
Nodes (6): UserRole, leaseholder, new, registered, tenant, HomeTabs

### Community 58 - "LocationRepository"
Cohesion: 0.20
Nodes (3): LocationRepository, StartupPermissionsHandler, View

### Community 59 - "ProfileEmptyState"
Cohesion: 0.28
Nodes (4): ProfileEmptyState, .body, ProfileTab, .body

### Community 62 - "BaseGreenCard"
Cohesion: 0.40
Nodes (3): BaseGreenCard, .body, .body

### Community 63 - "ProfileSessionStartedState"
Cohesion: 0.39
Nodes (3): ProfileHeader, .body, ProfileSessionStartedState

### Community 65 - "LocationError"
Cohesion: 0.17
Nodes (9): LocationError, emptyAddress, .errorDescription, geocodingFailed, permissionDenied, .requiresSettingsRedirect, servicesDisabled, timeout (+1 more)

### Community 66 - "PermissionStatus"
Cohesion: 0.17
Nodes (10): PermissionStatus, authorized, .canRequestDirectly, denied, .displayName, .isAuthorized, limited, notDetermined (+2 more)

### Community 67 - "PermissionType"
Cohesion: 0.18
Nodes (9): PermissionType, .id, locationWhenInUse, notifications, photoLibrary, .rationaleDescription, .systemImage, .title (+1 more)

### Community 68 - "PasswordRecoveryScreen"
Cohesion: 0.33
Nodes (3): View, PasswordRecoveryScreen, .body

### Community 69 - "LogoutBottomSheet"
Cohesion: 0.26
Nodes (6): LogoutBottomSheet, .body, .currentBinding, LogoutBottomSheetContent, .body, .descriptionText

### Community 70 - "CaseIterable"
Cohesion: 0.20
Nodes (9): UserType, leaseholder, registered, tenant, unregistered, RoomType, shared, single (+1 more)

### Community 71 - "DefaultButton"
Cohesion: 0.27
Nodes (3): DefaultButton, .body, DefaultButtonStyle

### Community 72 - "UpdateRentBottomSheet"
Cohesion: 0.29
Nodes (5): UpdateRentBottomSheet, .body, .currentBinding, UpdateRentBottomSheetContent, .body

### Community 74 - "PublishCurrentAddress"
Cohesion: 0.20
Nodes (7): PublishCurrentAddress, .body, .currentAddress1, .currentAddress2, .currentCity, .currentState, .currentZipCode

### Community 75 - "Sendable"
Cohesion: 0.17
Nodes (7): FlagsmithClient, AppRemoteConfigConstants, FlagsmithService, FlagsmithServiceImpl, FlagsmithConfigProvider, SupabaseConfig, SupabaseConfigProvider

### Community 76 - "View"
Cohesion: 0.36
Nodes (4): ContentView, .body, RoomieRadius, RoomieShapes

### Community 77 - "BaseListingCardSection"
Cohesion: 0.15
Nodes (6): BaseListingCardSection, .body, HideListingItem, .body, PersonalInfoScreen, .body

### Community 78 - "NavigationRouter"
Cohesion: 0.15
Nodes (7): PaymentIncidentItem, .body, PaymentsIncidents, .body, PaymentsServicesTab, .body, .body

### Community 79 - "ListingCardItem"
Cohesion: 0.30
Nodes (4): ExploreListingCard, ListingCardItem, SendInvite, .body

### Community 81 - "L10n"
Cohesion: 0.16
Nodes (6): L10n, Listing, Permissions, Validation, ChangePasswordScreen, .body

### Community 83 - "HomeNavigationBar"
Cohesion: 0.29
Nodes (3): HomeNavigationBar, .body, .selectedIndex

### Community 85 - "Listing"
Cohesion: 0.27
Nodes (5): Listing, ListingStatus, disponible, oculto, pendiente

### Community 86 - "LocationModel"
Cohesion: 0.20
Nodes (4): LocationModel, .coordinate, .formattedCoordinates, LocationRepositoryProtocol

### Community 87 - "BasicText"
Cohesion: 0.15
Nodes (8): BasicText, .body, ListingLocationSection, .body, LocationInfoMessage, .body, .highlightedText, .body

### Community 119 - "BaseSimpleButton"
Cohesion: 0.24
Nodes (4): .body, BaseSimpleButton, .body, BaseSimpleButtonStyle

### Community 122 - "PublishAddPaymentSection"
Cohesion: 0.22
Nodes (4): PublishAddPaymentSection, .body, .currentItems, .body

### Community 123 - "RateItem"
Cohesion: 0.21
Nodes (4): RateItem, .body, RateRoomie, .body

### Community 124 - "NotifyLeaveBottomSheet"
Cohesion: 0.29
Nodes (5): NotifyLeaveBottomSheet, .body, .currentBinding, NotifyLeaveBottomSheetContent, .body

### Community 132 - "SwiftUI"
Cohesion: 0.05
Nodes (20): Combine, CoreLocation, Foundation, MapKit, Observation, Orchard, Photos, PhotosUI (+12 more)

### Community 133 - ".body"
Cohesion: 0.29
Nodes (4): ListingGreenCard, ContactButton, ListingDetailScreen, .body

### Community 134 - "NavigationRouter"
Cohesion: 0.18
Nodes (5): RoomInfoPill, .body, .highlightedText, NavigationRouter, .isBottomSheetPresented

### Community 135 - "SettingsRoute"
Cohesion: 0.29
Nodes (8): SettingsRoute, ChangePasswordScreen, .id, NotificationsScreen, PersonalInfoScreen, PrivacyScreen, Settings, View

### Community 140 - "SettingOptionItem"
Cohesion: 0.42
Nodes (4): SettingOptionItem, .body, SettingOptionItemContent, .body

### Community 143 - "Identifiable"
Cohesion: 0.22
Nodes (7): Place, OnboardingRoute, .id, Login, PasswordRecovery, PasswordRecoveryConfirmation, SignIn

### Community 144 - "HomeTabsTenantLeaseholder"
Cohesion: 0.25
Nodes (8): HomeTabsTenantLeaseholder, home, .id, .item, payments, planner, profile, roomies

### Community 145 - "ProfileIsTenantInAddress"
Cohesion: 0.36
Nodes (3): ProfileIsTenantInAddress, .body, .currentBinding

### Community 148 - "SupabaseState"
Cohesion: 0.25
Nodes (5): SupabaseState, .description, error, initializing, ready

### Community 151 - "ListingClosePlacesCard"
Cohesion: 0.33
Nodes (4): ListingClosePlacesCard, .body, ListingPlaceItem, .body

### Community 153 - ".navigate"
Cohesion: 0.33
Nodes (3): ProfilePublishPlaceItem, .body, .body

### Community 155 - "ChatTenantConversationCard"
Cohesion: 0.40
Nodes (3): ChatTenantConversationCard, .body, .body

### Community 156 - "MapListingCard"
Cohesion: 0.40
Nodes (3): .body, MapListingCard, .body

## Knowledge Gaps
- **274 isolated node(s):** `.text`, `.body`, `unregistered`, `registered`, `tenant` (+269 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 485 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **84 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `String`, `AuthRepository`, `ProfileViewModel`, `RoomieTask`, `StarRatingBar`, `Font Assets & Definitions`, `HomeRoute`, `ListingReviewCard`, `Input`, `BottomSheetRoute`, `CodingKeys`, `SwitchItem`, `DeleteListingBottomSheet`, `ToggleChip`, `PaymentPaymentsItem`, `SupabaseProvider`, `PublishAddSection`, `HomeTabItem`, `BaseListingCardSection`, `Chip`, `NotificationItemCard`, `ChatMessageBox`, `BottomCTAButton`, `GreenCTAButton`, `DropdownInput`, `.body`, `RoomieSectionHeader`, `SelectedFile`, `Color`, `MonthlyPaymentItem`, `NotifyPaymentBottomSheet`, `ScreenConfig`, `SharedPaymentBottomSheet`, `Equatable`, `BaseCard`, `PlannerDestination`, `.body`, `LocalizedText`, `PasswordRecoveryConfirmationScreen`, `NetworkError`, `User`, `UserRole`, `ProfileEmptyState`, `StartupViewModel`, `HomeScaffold`, `ProfileSessionStartedState`, `ScreenTopBar`, `LocationError`, `PermissionStatus`, `PermissionType`, `PasswordRecoveryScreen`, `LogoutBottomSheet`, `CaseIterable`, `DefaultButton`, `UpdateRentBottomSheet`, `PublishCurrentAddress`, `Sendable`, `View`, `BaseListingCardSection`, `NavigationRouter`, `ListingCardItem`, `LocationService`, `L10n`, `ListingInfoSection`, `Listing`, `LocationModel`, `BasicText`, `BaseSimpleButton`, `PublishAddPaymentSection`, `RateItem`, `NotifyLeaveBottomSheet`, `PublishRules`, `InlineNavigationTitleModifier`, `.body`, `NavigationRouter`, `SettingsRoute`, `PublishAdd`, `PublishAmenities`, `PublishNearbyPlaces`, `.body`, `SettingOptionItem`, `SettingsRedirectAlert`, `Identifiable`, `ProfileIsTenantInAddress`, `PaymentRoomieItem`, `SupabaseState`, `BaseScaffold`, `PublishButton`, `ListingClosePlacesCard`, `.navigate`, `ChatTenantConversationCard`, `MapListingCard`, `ProfileCurrentAddress`, `.signUp`?**
  _High betweenness centrality (0.547) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `NavigationRouter` (e.g. with `ContentView` and `AppNavHost`) actually correct?**
  _`NavigationRouter` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `.text`, `.body`, `unregistered` to the rest of the system?**
  _274 weakly-connected nodes found - possible missing edges._
- **Should `ProfileViewModel` be split into smaller, more focused modules?**
  _Cohesion score 0.1111111111111111 - nodes in this community are weakly interconnected._
- **Why does `SwiftUI` connect `SwiftUI` to `String`, `StarRatingBar`, `Font Assets & Definitions`, `HomeRoute`, `ListingReviewCard`, `Typography & Font Tokens`, `Input`, `SwitchItem`, `DeleteListingBottomSheet`, `BaseBottomSheet`, `ToggleChip`, `PaymentPaymentsItem`, `PublishAddSection`, `BaseListingCardSection`, `Chip`, `NotificationItemCard`, `ChatMessageBox`, `BottomCTAButton`, `ChatTenantConversationCard`, `GreenCTAButton`, `DropdownInput`, `ExploreList`, `.body`, `RoomieSectionHeader`, `BeigeButton`, `RoundCheckBox`, `String`, `Color`, `MonthlyPaymentItem`, `NotifyPaymentBottomSheet`, `ScreenConfig`, `SharedPaymentBottomSheet`, `BaseCard`, `PlannerDestination`, `.body`, `LocalizedText`, `ViewModifier`, `UserRole`, `LocationRepository`, `ProfileEmptyState`, `HomeScaffold`, `BaseGreenCard`, `ProfileSessionStartedState`, `ScreenTopBar`, `PasswordRecoveryScreen`, `LogoutBottomSheet`, `DefaultButton`, `UpdateRentBottomSheet`, `PublishCurrentAddress`, `View`, `BaseListingCardSection`, `NavigationRouter`, `ListingCardItem`, `L10n`, `View`, `HomeNavigationBar`, `ListingInfoSection`, `BasicText`, `BaseSimpleButton`, `.body`, `CardBackground`, `PublishAddPaymentSection`, `RateItem`, `NotifyLeaveBottomSheet`, `PublishRules`, `InlineNavigationTitleModifier`, `.body`, `NavigationRouter`, `SettingsRoute`, `PublishAdd`, `PublishAmenities`, `PublishNearbyPlaces`, `.body`, `SettingOptionItem`, `PermissionExplanationDialog`, `SettingsRedirectAlert`, `ProfileIsTenantInAddress`, `PaymentRoomieItem`, `BaseScaffold`, `PublishButton`, `ListingClosePlacesCard`, `ProfileScreen`, `.navigate`, `ViewModifier`, `ChatTenantConversationCard`, `MapListingCard`, `PrivacyScreen`, `ExploreMap`, `ManageListingScreen`, `SettingsScreen`, `ListingPhotoSection`, `ProfileCurrentAddress`, `ListingCreateEditScreen`?**
  _High betweenness centrality (0.112) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `LocalizedText` (e.g. with `.body` and `.body`) actually correct?**
  _`LocalizedText` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Should `Font Assets & Definitions` be split into smaller, more focused modules?**
  _Cohesion score 0.10160427807486631 - nodes in this community are weakly interconnected._