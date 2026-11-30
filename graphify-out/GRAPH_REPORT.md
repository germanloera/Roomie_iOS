# Graph Report - TrustedRoomie  (2026-11-30)

## Corpus Check
- 242 files · ~57,637 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 23 file(s) not represented in the graph (top: .ttf 13, (none) 2, .plist 2)

## Summary
- 1789 nodes · 3849 edges · 187 communities (94 shown, 93 thin omitted)
- Extraction: 90% EXTRACTED · 10% INFERRED · 0% AMBIGUOUS · INFERRED: 391 edges (avg confidence: 0.85)
- Token cost: 0 input · 0 output

## Graph Freshness
- Built from commit: `f0a68a3a`
- Run `git rev-parse HEAD` and compare to check if the graph is stale.
- Run `graphify update .` after code changes (no API cost).

## Community Hubs (Navigation)
- String
- AuthRepository
- PermissionManager
- ProfileViewModel
- RoomieTask
- StarRatingBar
- ButtonStyle
- Font Assets & Definitions
- HomeRoute
- ListingReviewCard
- Typography & Font Tokens
- InputFormat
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
- ProfileContactSection
- RoomieSectionHeader
- BeigeButton
- RoundCheckBox
- String
- SelectedFile
- Color
- MonthlyPaymentItem
- NotifyPaymentBottomSheet
- TitleModifier
- SharedPaymentBottomSheet
- DocumentPickerRepresentable
- Equatable
- PublishAddText
- PlannerDestination
- CancellableHolder
- .body
- LocalizedText
- ViewModifier
- PasswordRecoveryConfirmationScreen
- ExplorerView
- User
- UserRole
- LocationRepository
- .body
- StartupViewModel
- HomeScaffold
- BaseGreenCard
- ProfileSessionStartedState
- Input
- LocationError
- PermissionStatus
- PermissionType
- Foundation
- LogoutBottomSheet
- UserType
- DefaultButton
- UpdateRentBottomSheet
- PermissionManagerProtocol
- MyApp
- Sendable
- View
- HideListingItem
- NavigationRouter
- ListingCardItem
- LocationService
- InputWithLabel
- HomeNavigationBar
- PlannerEventTab
- Listing
- LocationModel
- BasicText
- BaseSimpleButton
- .body
- FilePickerRepository.swift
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
- CodingKeys
- PaymentRoomieItem
- SupabaseProvider
- BaseScaffold
- BaseViewModel.swift
- ListingClosePlacesCard
- RoomieTypography.swift
- .navigate
- ViewModifier
- PermissionManager.swift
- MapListingCard
- .navigate
- ExploreMap
- BaseCard
- PublishListingInfo
- .body
- ListingCreateEditScreen
- EventItem
- TaskItem
- CaseIterable
- LocationRepositoryProtocol
- TopBarButton
- PaymentIncidentItem
- AddEventItem
- AddTaskItem
- RoomieListItem
- ListingLocationSection.swift
- RateRoomie

## God Nodes (most connected - your core abstractions)
1. `NavigationRouter` - 169 edges
2. `LocalizedText` - 70 edges
3. `PermissionManager` - 35 edges
4. `BaseCard` - 31 edges
5. `PermissionStatus` - 31 edges
6. `Input` - 27 edges
7. `InputFormat` - 25 edges
8. `SelectedFile` - 25 edges
9. `InputWithLabel` - 23 edges
10. `PermissionType` - 23 edges

## Surprising Connections (you probably didn't know these)
- `.body` --calls--> `BaseSimpleButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/DeleteListingBottomSheet.swift → TrustedRoomie/UI/Components/Common/BaseSimpleButton.swift
- `.body` --calls--> `BaseSimpleButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/LogoutBottomSheet.swift → TrustedRoomie/UI/Components/Common/BaseSimpleButton.swift
- `.body` --calls--> `BaseSimpleButton`  [INFERRED]
  TrustedRoomie/UI/Components/BottomSheets/NotifyLeaveBottomSheet.swift → TrustedRoomie/UI/Components/Common/BaseSimpleButton.swift
- `.body` --calls--> `Input`  [INFERRED]
  TrustedRoomie/UI/Components/Common/InputWithLabel.swift → TrustedRoomie/UI/Components/Common/Input.swift
- `.body` --calls--> `InputWithLabel`  [INFERRED]
  TrustedRoomie/UI/Components/Listing/Publish/PublishListingInfo.swift → TrustedRoomie/UI/Components/Common/InputWithLabel.swift

## Import Cycles
- None detected.

## Communities (187 total, 93 thin omitted)

### Community 0 - "String"
Cohesion: 0.29
Nodes (6): ApartmentHistoryItem, .id, ApartmentItem, .body, ProfileHistory, .body

### Community 1 - "AuthRepository"
Cohesion: 0.19
Nodes (7): AuthRepository, LoginScreen, .body, .body, .body, HomeViewModel, OnboardingViewModel

### Community 3 - "ProfileViewModel"
Cohesion: 0.20
Nodes (5): Orchard, .body, ProfileViewModel, e(), i()

### Community 4 - "RoomieTask"
Cohesion: 0.09
Nodes (15): ContentView, .body, RoomieTask, NetworkError, decodingError, .errorDescription, httpError, invalidResponse (+7 more)

### Community 5 - "StarRatingBar"
Cohesion: 0.17
Nodes (5): StarRatingBar, .body, .displayText, ListingInfoSection, .body

### Community 6 - "ButtonStyle"
Cohesion: 0.21
Nodes (3): .body, RoomiePineButtonStyle, RoomiePrimaryButtonStyle

### Community 7 - "Font Assets & Definitions"
Cohesion: 0.10
Nodes (21): AppFont, DMSans, extraBold, extraLight, light, medium, .name, regular (+13 more)

### Community 8 - "HomeRoute"
Cohesion: 0.19
Nodes (11): HomeRoute, Home, .id, LeaveRequest, ListingDetails, Messages, NotificationRoute, ProfilePublishPlace (+3 more)

### Community 9 - "ListingReviewCard"
Cohesion: 0.13
Nodes (9): ListingPlaceReviews, .body, ListingReviewCard, .body, .highlightedText, ListingTenantReview, .body, ProfileReviewsSection (+1 more)

### Community 10 - "Typography & Font Tokens"
Cohesion: 0.12
Nodes (14): RoomieTextStyle, bodyLarge, bodyMedium, displayLarge, displayMedium, .font, headlineLarge, headlineMedium (+6 more)

### Community 14 - "InputFormat"
Cohesion: 0.11
Nodes (12): InputFormat, currency, customMask, .keyboardType, none, number, phone, FormattedText (+4 more)

### Community 15 - "BottomSheetRoute"
Cohesion: 0.14
Nodes (9): BottomSheetRoute, custom, deleteListing, .id, logout, notifyLeave, notifyPayment, sharedPayment (+1 more)

### Community 16 - "CodingKeys"
Cohesion: 0.06
Nodes (34): CodingKeys, coverPhotoUrl, createdAt, currency, hue, id, mapX, mapY (+26 more)

### Community 17 - "SwitchItem"
Cohesion: 0.13
Nodes (7): SwitchItem, .currentBinding, ProfileIsTenantInAddress, .body, .currentBinding, NotificationsScreen, .body

### Community 18 - "DeleteListingBottomSheet"
Cohesion: 0.26
Nodes (5): DeleteListingBottomSheet, .body, .currentBinding, DeleteListingBottomSheetContent, .body

### Community 19 - "BaseBottomSheet"
Cohesion: 0.26
Nodes (3): BaseBottomSheet, .body, View

### Community 20 - "ToggleChip"
Cohesion: 0.06
Nodes (14): CardBackground, ToolbarContent, View, ToggleChip, .backgroundColor, .body, .currentBinding, .selectedValue (+6 more)

### Community 21 - "PaymentPaymentsItem"
Cohesion: 0.27
Nodes (4): PaymentPaymentsItem, .body, .titleFont, RoomiePaymentEntry

### Community 22 - "SupabaseProvider"
Cohesion: 0.13
Nodes (5): AuthRepositoryImpl, .sessionPublisher, AuthResult, error, success

### Community 23 - "PublishAddSection"
Cohesion: 0.24
Nodes (3): PublishAddSection, .body, .currentItems

### Community 24 - "HomeTabItem"
Cohesion: 0.17
Nodes (14): HomeTabItem, HomeTabsRegistered, chats, explore, .id, .item, notifications, profile (+6 more)

### Community 25 - "BaseListingCardSection"
Cohesion: 0.08
Nodes (15): BaseListingCardSection, .body, ListingAmenitiesCard, .body, ListingRuleItem, .body, ListingRulesCard, .body (+7 more)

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
Cohesion: 0.16
Nodes (8): BottomCTAButton, .subtitleTextColor, .body, .body, .body, PublishButton, .body, .body

### Community 30 - "ChatTenantConversationCard"
Cohesion: 0.21
Nodes (6): ChatTenantConversationCard, .body, ChatTab, .body, ChatTabContent, .body

### Community 31 - "GreenCTAButton"
Cohesion: 0.24
Nodes (6): GreenCTAButton, .body, GreenCTAButtonStyle, RedCTAButton, .body, .body

### Community 32 - "DropdownInput"
Cohesion: 0.09
Nodes (18): DropdownOption, DropdownInput, .body, .currentOption, .floatingMenu, .resolvedErrorMessage, .shouldShowError, DropdownPreviewContainer (+10 more)

### Community 33 - "ExploreList"
Cohesion: 0.28
Nodes (4): MapView, ExploreTab, .body, ExploreTabViewModel

### Community 35 - "RoomieSectionHeader"
Cohesion: 0.24
Nodes (4): RoomieSectionHeader, .body, RoomiesTab, .body

### Community 36 - "BeigeButton"
Cohesion: 0.28
Nodes (3): BeigeButton, .body, BeigeButtonStyle

### Community 37 - "RoundCheckBox"
Cohesion: 0.23
Nodes (6): RoundCheckBox, .body, .currentBgColor, .currentBinding, .currentBorderColor, .isChecked

### Community 38 - "String"
Cohesion: 0.11
Nodes (8): EmptyExampleView, L10n, Listing, Permissions, Validation, String, InputRestriction, ListingGreenCard

### Community 39 - "SelectedFile"
Cohesion: 0.05
Nodes (14): FilePickerMode, .defaultDocumentTypes, documents, photos, SelectedFile, .formattedSize, .isImage, FilePickerRepository (+6 more)

### Community 40 - "Color"
Cohesion: 0.15
Nodes (10): SendInviteBottomBar, LeaveRequestBottomBar, .body, Color, .roomie, RoomieColorTokens, RoomiePalette, .ScreenBgBrush (+2 more)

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

### Community 47 - "PublishAddText"
Cohesion: 0.25
Nodes (5): PublishAddMultipleText, .body, PublishAddText, .body, .currentBinding

### Community 48 - "PlannerDestination"
Cohesion: 0.16
Nodes (12): PaymentsDestination, .id, incidents, .label, services, PaymentsScreen, PlannerDestination, events (+4 more)

### Community 50 - ".body"
Cohesion: 0.24
Nodes (4): HomeGreenHeaderCard, .body, HomeTab, .body

### Community 51 - "LocalizedText"
Cohesion: 0.13
Nodes (7): LocalizedText, .text, ScreenTopBar, LeavingRequestNotification, .body, ProfileEmptyState, .body

### Community 52 - "ViewModifier"
Cohesion: 0.43
Nodes (3): RoomieCardModifier, RoomieGlassCardModifier, View

### Community 53 - "PasswordRecoveryConfirmationScreen"
Cohesion: 0.16
Nodes (6): View, PasswordRecoveryConfirmationScreen, .message, PasswordRecoveryScreen, .body, SignInScreen

### Community 54 - "ExplorerView"
Cohesion: 0.14
Nodes (14): ExplorerHeader, .body, PreviewWrapper, .body, ExplorerView, .id, list, map (+6 more)

### Community 56 - "User"
Cohesion: 0.13
Nodes (5): EmergencyContact, User, SupabaseRepository, SupabaseRepositoryProtocol, UserUpdatePayload

### Community 57 - "UserRole"
Cohesion: 0.17
Nodes (9): UserRole, leaseholder, new, registered, tenant, .body, HomeScreen, .body (+1 more)

### Community 58 - "LocationRepository"
Cohesion: 0.31
Nodes (3): LocationRepository, StartupPermissionsHandler, View

### Community 59 - ".body"
Cohesion: 0.31
Nodes (4): .tabItems, .body, ProfileTab, .body

### Community 62 - "BaseGreenCard"
Cohesion: 0.40
Nodes (3): BaseGreenCard, .body, .body

### Community 63 - "ProfileSessionStartedState"
Cohesion: 0.22
Nodes (5): ProfileScreen, .body, ProfileHeader, .body, ProfileSessionStartedState

### Community 64 - "Input"
Cohesion: 0.18
Nodes (9): Input, .currentRawText, .shouldShowError, InputWithIcon, .body, .currentTextBinding, MapTop, .body (+1 more)

### Community 65 - "LocationError"
Cohesion: 0.18
Nodes (9): LocationError, emptyAddress, .errorDescription, geocodingFailed, permissionDenied, .requiresSettingsRedirect, servicesDisabled, timeout (+1 more)

### Community 66 - "PermissionStatus"
Cohesion: 0.17
Nodes (10): PermissionStatus, authorized, .canRequestDirectly, denied, .displayName, .isAuthorized, limited, notDetermined (+2 more)

### Community 67 - "PermissionType"
Cohesion: 0.18
Nodes (9): PermissionType, .id, locationWhenInUse, notifications, photoLibrary, .rationaleDescription, .systemImage, .title (+1 more)

### Community 68 - "Foundation"
Cohesion: 0.23
Nodes (3): Combine, Foundation, Supabase

### Community 69 - "LogoutBottomSheet"
Cohesion: 0.26
Nodes (6): LogoutBottomSheet, .body, .currentBinding, LogoutBottomSheetContent, .body, .descriptionText

### Community 70 - "UserType"
Cohesion: 0.33
Nodes (5): UserType, leaseholder, registered, tenant, unregistered

### Community 71 - "DefaultButton"
Cohesion: 0.27
Nodes (3): DefaultButton, .body, DefaultButtonStyle

### Community 72 - "UpdateRentBottomSheet"
Cohesion: 0.29
Nodes (5): UpdateRentBottomSheet, .body, .currentBinding, UpdateRentBottomSheetContent, .body

### Community 74 - "MyApp"
Cohesion: 0.18
Nodes (5): MyApp, .body, AppNavHost, NavigationScreen, .body

### Community 75 - "Sendable"
Cohesion: 0.13
Nodes (11): FlagsmithClient, AppRemoteConfigConstants, FlagsmithService, FlagsmithServiceImpl, FlagsmithConfigProvider, SupabaseConfig, SupabaseConfigError, .errorDescription (+3 more)

### Community 78 - "NavigationRouter"
Cohesion: 0.15
Nodes (7): HomeTabHeader, .body, PaymentsIncidents, .body, PaymentsServicesTab, .body, .body

### Community 79 - "ListingCardItem"
Cohesion: 0.23
Nodes (4): ExploreListingCard, ListingCardItem, SendInvite, ManageListingScreen

### Community 81 - "InputWithLabel"
Cohesion: 0.21
Nodes (4): InputWithLabel, .body, ChangePasswordScreen, .body

### Community 83 - "HomeNavigationBar"
Cohesion: 0.29
Nodes (3): HomeNavigationBar, .body, .selectedIndex

### Community 84 - "PlannerEventTab"
Cohesion: 0.22
Nodes (5): PlannerEventTab, .body, PlannerTasks, .body, .body

### Community 85 - "Listing"
Cohesion: 0.19
Nodes (5): Listing, ListingStatus, disponible, oculto, pendiente

### Community 86 - "LocationModel"
Cohesion: 0.25
Nodes (3): LocationModel, .coordinate, .formattedCoordinates

### Community 87 - "BasicText"
Cohesion: 0.11
Nodes (11): BasicText, .body, Place, RoomInfoPill, .body, .highlightedText, ListingLocationSection, .body (+3 more)

### Community 119 - "BaseSimpleButton"
Cohesion: 0.27
Nodes (3): BaseSimpleButton, .body, BaseSimpleButtonStyle

### Community 122 - "PublishAddPaymentSection"
Cohesion: 0.22
Nodes (4): PublishAddPaymentSection, .body, .currentItems, .body

### Community 124 - "NotifyLeaveBottomSheet"
Cohesion: 0.29
Nodes (5): NotifyLeaveBottomSheet, .body, .currentBinding, NotifyLeaveBottomSheetContent, .body

### Community 131 - "InlineNavigationTitleModifier"
Cohesion: 0.17
Nodes (4): InlineNavigationTitleModifier, Optional, .isBlank, .orEmpty

### Community 133 - ".body"
Cohesion: 0.23
Nodes (6): ListingPhotoSection, .body, ContactButton, .body, ListingDetailScreen, .body

### Community 134 - "NavigationRouter"
Cohesion: 0.19
Nodes (15): TabEnum, chat, home, list, map, notifications, payments, profile (+7 more)

### Community 135 - "SettingsRoute"
Cohesion: 0.17
Nodes (10): SettingsRoute, ChangePasswordScreen, .id, NotificationsScreen, PersonalInfoScreen, PrivacyScreen, Settings, View (+2 more)

### Community 140 - "SettingOptionItem"
Cohesion: 0.42
Nodes (4): SettingOptionItem, .body, SettingOptionItemContent, .body

### Community 143 - "Identifiable"
Cohesion: 0.29
Nodes (6): OnboardingRoute, .id, Login, PasswordRecovery, PasswordRecoveryConfirmation, SignIn

### Community 144 - "HomeTabsTenantLeaseholder"
Cohesion: 0.29
Nodes (7): HomeTabsTenantLeaseholder, home, .id, payments, planner, profile, roomies

### Community 145 - "CodingKeys"
Cohesion: 0.25
Nodes (8): CodingKeys, createdAt, id, name, phone, relation, updatedAt, userId

### Community 148 - "SupabaseProvider"
Cohesion: 0.10
Nodes (9): SupabaseProvider, .state, .statePublisher, .states, SupabaseState, .description, error, initializing (+1 more)

### Community 149 - "BaseScaffold"
Cohesion: 0.32
Nodes (3): BaseScaffold, .body, .body

### Community 151 - "ListingClosePlacesCard"
Cohesion: 0.33
Nodes (4): ListingClosePlacesCard, .body, ListingPlaceItem, .body

### Community 152 - "RoomieTypography.swift"
Cohesion: 0.38
Nodes (4): Font, RoomieFontTokens, RoomieTypographyModifier, View

### Community 153 - ".navigate"
Cohesion: 0.40
Nodes (3): ProfilePublishPlaceItem, .body, .body

### Community 155 - "PermissionManager.swift"
Cohesion: 0.33
Nodes (3): CoreLocation, Photos, UserNotifications

### Community 156 - "MapListingCard"
Cohesion: 0.24
Nodes (4): ExploreList, .body, MapListingCard, .body

### Community 157 - ".navigate"
Cohesion: 0.18
Nodes (4): ProfileCurrentAddress, .body, PrivacyScreen, .body

### Community 159 - "BaseCard"
Cohesion: 0.40
Nodes (3): BaseCard, .body, .body

### Community 162 - ".body"
Cohesion: 0.40
Nodes (3): PublishPhotoItems, .body, .body

### Community 173 - "CaseIterable"
Cohesion: 0.40
Nodes (4): RoomType, shared, single, suite

## Knowledge Gaps
- **282 isolated node(s):** `map`, `list`, `chat`, `notifications`, `profile` (+277 more)
  These have ≤1 connection - possible missing edges. (Counts symbols only; 497 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **93 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `String` connect `String` to `String`, `AuthRepository`, `ProfileViewModel`, `RoomieTask`, `StarRatingBar`, `Font Assets & Definitions`, `HomeRoute`, `ListingReviewCard`, `InputFormat`, `BottomSheetRoute`, `CodingKeys`, `SwitchItem`, `DeleteListingBottomSheet`, `ToggleChip`, `PaymentPaymentsItem`, `SupabaseProvider`, `PublishAddSection`, `HomeTabItem`, `BaseListingCardSection`, `Chip`, `NotificationItemCard`, `ChatMessageBox`, `BottomCTAButton`, `ChatTenantConversationCard`, `GreenCTAButton`, `DropdownInput`, `ProfileContactSection`, `RoomieSectionHeader`, `SelectedFile`, `Color`, `MonthlyPaymentItem`, `NotifyPaymentBottomSheet`, `SharedPaymentBottomSheet`, `Equatable`, `PublishAddText`, `PlannerDestination`, `.body`, `LocalizedText`, `PasswordRecoveryConfirmationScreen`, `ExplorerView`, `User`, `UserRole`, `LocationRepository`, `StartupViewModel`, `HomeScaffold`, `ProfileSessionStartedState`, `Input`, `LocationError`, `PermissionStatus`, `PermissionType`, `LogoutBottomSheet`, `UserType`, `DefaultButton`, `UpdateRentBottomSheet`, `Sendable`, `View`, `HideListingItem`, `ListingCardItem`, `LocationService`, `InputWithLabel`, `Listing`, `LocationModel`, `BasicText`, `BaseSimpleButton`, `PublishAddPaymentSection`, `RateItem`, `NotifyLeaveBottomSheet`, `PublishRules`, `InlineNavigationTitleModifier`, `.body`, `NavigationRouter`, `SettingsRoute`, `PublishAdd`, `PublishAmenities`, `PublishNearbyPlaces`, `.body`, `SettingOptionItem`, `SettingsRedirectAlert`, `Identifiable`, `CodingKeys`, `PaymentRoomieItem`, `SupabaseProvider`, `BaseScaffold`, `ListingClosePlacesCard`, `.navigate`, `MapListingCard`, `.navigate`, `PublishListingInfo`, `.body`, `EventItem`, `TaskItem`, `.init`, `CaseIterable`, `LocationRepositoryProtocol`, `TopBarButton`, `PaymentIncidentItem`, `AddEventItem`, `AddTaskItem`, `RoomieListItem`, `RateRoomie`?**
  _High betweenness centrality (0.519) - this node is a cross-community bridge._
- **Are the 2 inferred relationships involving `NavigationRouter` (e.g. with `ContentView` and `AppNavHost`) actually correct?**
  _`NavigationRouter` has 2 INFERRED edges - model-reasoned connections that need verification._
- **What connects `map`, `list`, `chat` to the rest of the system?**
  _282 weakly-connected nodes found - possible missing edges._
- **Should `RoomieTask` be split into smaller, more focused modules?**
  _Cohesion score 0.08571428571428572 - nodes in this community are weakly interconnected._
- **Why does `SwiftUI` connect `SwiftUI` to `String`, `RoomieTask`, `StarRatingBar`, `Font Assets & Definitions`, `HomeRoute`, `ListingReviewCard`, `InputFormat`, `SwitchItem`, `DeleteListingBottomSheet`, `BaseBottomSheet`, `ToggleChip`, `PaymentPaymentsItem`, `PublishAddSection`, `BaseListingCardSection`, `Chip`, `NotificationItemCard`, `ChatMessageBox`, `BottomCTAButton`, `ChatTenantConversationCard`, `GreenCTAButton`, `DropdownInput`, `ProfileContactSection`, `RoomieSectionHeader`, `BeigeButton`, `RoundCheckBox`, `String`, `Color`, `MonthlyPaymentItem`, `NotifyPaymentBottomSheet`, `TitleModifier`, `SharedPaymentBottomSheet`, `PublishAddText`, `PlannerDestination`, `.body`, `LocalizedText`, `ViewModifier`, `PasswordRecoveryConfirmationScreen`, `ExplorerView`, `UserRole`, `LocationRepository`, `HomeScaffold`, `BaseGreenCard`, `ProfileSessionStartedState`, `Input`, `Foundation`, `LogoutBottomSheet`, `DefaultButton`, `UpdateRentBottomSheet`, `MyApp`, `View`, `HideListingItem`, `NavigationRouter`, `ListingCardItem`, `InputWithLabel`, `HomeNavigationBar`, `PlannerEventTab`, `BasicText`, `BaseSimpleButton`, `.body`, `FilePickerRepository.swift`, `PublishAddPaymentSection`, `RateItem`, `NotifyLeaveBottomSheet`, `PublishRules`, `InlineNavigationTitleModifier`, `.body`, `SettingsRoute`, `PublishAdd`, `PublishAmenities`, `PublishNearbyPlaces`, `.body`, `SettingOptionItem`, `PermissionExplanationDialog`, `SettingsRedirectAlert`, `PaymentRoomieItem`, `BaseScaffold`, `ListingClosePlacesCard`, `RoomieTypography.swift`, `.navigate`, `ViewModifier`, `PermissionManager.swift`, `MapListingCard`, `.navigate`, `ExploreMap`, `BaseCard`, `PublishListingInfo`, `.body`, `ListingCreateEditScreen`, `EventItem`, `TaskItem`, `TopBarButton`, `PaymentIncidentItem`, `AddEventItem`, `AddTaskItem`, `RoomieListItem`, `ListingLocationSection.swift`, `RateRoomie`?**
  _High betweenness centrality (0.136) - this node is a cross-community bridge._
- **Are the 3 inferred relationships involving `LocalizedText` (e.g. with `.body` and `.body`) actually correct?**
  _`LocalizedText` has 3 INFERRED edges - model-reasoned connections that need verification._
- **Should `Font Assets & Definitions` be split into smaller, more focused modules?**
  _Cohesion score 0.10160427807486631 - nodes in this community are weakly interconnected._