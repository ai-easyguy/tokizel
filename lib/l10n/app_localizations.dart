import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ko'),
  ];

  /// No description provided for @tagline.
  ///
  /// In ko, this message translates to:
  /// **'Claude · ChatGPT · Gemini · Grok 사용량을 한눈에'**
  String get tagline;

  /// No description provided for @promiseLocal.
  ///
  /// In ko, this message translates to:
  /// **'로그인 정보는 이 폰에만 저장돼요'**
  String get promiseLocal;

  /// No description provided for @promiseNoServer.
  ///
  /// In ko, this message translates to:
  /// **'개발자 서버가 없고, 대화 내용은 읽지 않아요'**
  String get promiseNoServer;

  /// No description provided for @promiseFree.
  ///
  /// In ko, this message translates to:
  /// **'광고 없이 무료예요'**
  String get promiseFree;

  /// No description provided for @disclaimerCheck.
  ///
  /// In ko, this message translates to:
  /// **'이 앱은 Anthropic·OpenAI·Google·xAI의 공식 앱이 아니며, 서비스 측 변경으로 작동이 멈출 수 있음을 이해합니다.'**
  String get disclaimerCheck;

  /// No description provided for @start.
  ///
  /// In ko, this message translates to:
  /// **'시작하기'**
  String get start;

  /// No description provided for @connectTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service} 연결하기'**
  String connectTitle(String service);

  /// No description provided for @connectBody.
  ///
  /// In ko, this message translates to:
  /// **'평소처럼 로그인만 하면 5시간·주간 사용량을 보여드려요.'**
  String get connectBody;

  /// No description provided for @connectBodyGrok.
  ///
  /// In ko, this message translates to:
  /// **'평소처럼 로그인만 하면 남은 질문 수를 보여드려요.'**
  String get connectBodyGrok;

  /// No description provided for @connectButton.
  ///
  /// In ko, this message translates to:
  /// **'로그인'**
  String get connectButton;

  /// No description provided for @loginTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service} 로그인'**
  String loginTitle(String service);

  /// No description provided for @loginCheck.
  ///
  /// In ko, this message translates to:
  /// **'로그인 확인'**
  String get loginCheck;

  /// No description provided for @loginDiag.
  ///
  /// In ko, this message translates to:
  /// **'진단 정보'**
  String get loginDiag;

  /// No description provided for @loginDiagHint.
  ///
  /// In ko, this message translates to:
  /// **'로그인이 막히면 아래 내용을 복사해서 보내 주세요. 접속한 주소와 단계만 적혀 있고, 아이디·비밀번호 같은 계정 정보는 들어 있지 않아요.'**
  String get loginDiagHint;

  /// No description provided for @loginDiagCopy.
  ///
  /// In ko, this message translates to:
  /// **'복사'**
  String get loginDiagCopy;

  /// No description provided for @loginDiagCopied.
  ///
  /// In ko, this message translates to:
  /// **'복사했어요'**
  String get loginDiagCopied;

  /// No description provided for @loginChecking.
  ///
  /// In ko, this message translates to:
  /// **'로그인 확인 중…'**
  String get loginChecking;

  /// No description provided for @loginFailed.
  ///
  /// In ko, this message translates to:
  /// **'로그인을 확인하지 못했어요. 다시 시도해 주세요.'**
  String get loginFailed;

  /// No description provided for @loginNotFinished.
  ///
  /// In ko, this message translates to:
  /// **'아직 로그인 중이에요. 로그인을 끝까지 마친 뒤 눌러 주세요.'**
  String get loginNotFinished;

  /// No description provided for @loginDone.
  ///
  /// In ko, this message translates to:
  /// **'연결됐어요'**
  String get loginDone;

  /// No description provided for @bannerClaude.
  ///
  /// In ko, this message translates to:
  /// **'Google로 가입했어도 같은 Gmail 주소를 이메일 칸에 넣고 \'이메일로 계속\' → 메일로 받은 코드로 로그인할 수 있어요.'**
  String get bannerClaude;

  /// No description provided for @bannerChatgpt.
  ///
  /// In ko, this message translates to:
  /// **'Google 로그인이 막히면 같은 Gmail 주소를 이메일 칸에 넣고 이메일 코드로 로그인하세요.'**
  String get bannerChatgpt;

  /// No description provided for @loggedOutTitle.
  ///
  /// In ko, this message translates to:
  /// **'로그인이 풀렸어요'**
  String get loggedOutTitle;

  /// No description provided for @loggedOutBody.
  ///
  /// In ko, this message translates to:
  /// **'{service}에 다시 로그인하면 사용량을 계속 보여드려요.'**
  String loggedOutBody(String service);

  /// No description provided for @relogin.
  ///
  /// In ko, this message translates to:
  /// **'다시 로그인'**
  String get relogin;

  /// No description provided for @planBadge.
  ///
  /// In ko, this message translates to:
  /// **'{plan} 구독 중'**
  String planBadge(String plan);

  /// No description provided for @fiveHourLimit.
  ///
  /// In ko, this message translates to:
  /// **'5시간 한도'**
  String get fiveHourLimit;

  /// No description provided for @weeklyLimit.
  ///
  /// In ko, this message translates to:
  /// **'주간 한도'**
  String get weeklyLimit;

  /// No description provided for @otherLimit.
  ///
  /// In ko, this message translates to:
  /// **'기타 한도'**
  String get otherLimit;

  /// No description provided for @modelLimitShare.
  ///
  /// In ko, this message translates to:
  /// **'{model} · 주간 한도의 최대 {pct}%'**
  String modelLimitShare(String model, String pct);

  /// No description provided for @modelLimit.
  ///
  /// In ko, this message translates to:
  /// **'{model} · 주간 한도'**
  String modelLimit(String model);

  /// No description provided for @levelOk.
  ///
  /// In ko, this message translates to:
  /// **'여유'**
  String get levelOk;

  /// No description provided for @levelMid.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get levelMid;

  /// No description provided for @levelWarn.
  ///
  /// In ko, this message translates to:
  /// **'주의'**
  String get levelWarn;

  /// No description provided for @levelDanger.
  ///
  /// In ko, this message translates to:
  /// **'소진'**
  String get levelDanger;

  /// No description provided for @resetAt.
  ///
  /// In ko, this message translates to:
  /// **'{time} 초기화'**
  String resetAt(String time);

  /// No description provided for @projected.
  ///
  /// In ko, this message translates to:
  /// **'예상 {pct}%'**
  String projected(String pct);

  /// No description provided for @paceSlow.
  ///
  /// In ko, this message translates to:
  /// **'적정 속도보다 느려요 — 여유 있음'**
  String get paceSlow;

  /// No description provided for @paceOnTrack.
  ///
  /// In ko, this message translates to:
  /// **'적정 속도예요'**
  String get paceOnTrack;

  /// No description provided for @paceFast.
  ///
  /// In ko, this message translates to:
  /// **'적정 속도보다 빨라요'**
  String get paceFast;

  /// No description provided for @paceRunOut.
  ///
  /// In ko, this message translates to:
  /// **'적정 속도보다 빨라요 — {time}쯤 소진 예상'**
  String paceRunOut(String time);

  /// No description provided for @exhausted.
  ///
  /// In ko, this message translates to:
  /// **'소진됨 · {time}에 다시 쓸 수 있어요'**
  String exhausted(String time);

  /// No description provided for @exhaustedNoTime.
  ///
  /// In ko, this message translates to:
  /// **'소진됨'**
  String get exhaustedNoTime;

  /// No description provided for @lastRefreshed.
  ///
  /// In ko, this message translates to:
  /// **'마지막 새로고침 {time}'**
  String lastRefreshed(String time);

  /// No description provided for @staleNote.
  ///
  /// In ko, this message translates to:
  /// **'업데이트 안 됨'**
  String get staleNote;

  /// No description provided for @cannotLoad.
  ///
  /// In ko, this message translates to:
  /// **'지금은 불러올 수 없어요'**
  String get cannotLoad;

  /// No description provided for @justUpdated.
  ///
  /// In ko, this message translates to:
  /// **'방금 새로고침했어요. 10초 뒤에 다시 시도해 주세요.'**
  String get justUpdated;

  /// No description provided for @serviceDisabled.
  ///
  /// In ko, this message translates to:
  /// **'이 서비스는 잠시 사용할 수 없어요'**
  String get serviceDisabled;

  /// No description provided for @noDataYet.
  ///
  /// In ko, this message translates to:
  /// **'아직 사용량을 불러오지 못했어요. 아래로 당겨 새로고침해 보세요.'**
  String get noDataYet;

  /// No description provided for @refresh.
  ///
  /// In ko, this message translates to:
  /// **'새로고침'**
  String get refresh;

  /// No description provided for @settings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings;

  /// No description provided for @updateRequired.
  ///
  /// In ko, this message translates to:
  /// **'새 버전이 있어요. 스토어에서 업데이트해 주세요.'**
  String get updateRequired;

  /// No description provided for @settingsTheme.
  ///
  /// In ko, this message translates to:
  /// **'테마'**
  String get settingsTheme;

  /// No description provided for @themeSystem.
  ///
  /// In ko, this message translates to:
  /// **'시스템'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ko, this message translates to:
  /// **'라이트'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ko, this message translates to:
  /// **'다크'**
  String get themeDark;

  /// No description provided for @settingsNotifications.
  ///
  /// In ko, this message translates to:
  /// **'알림'**
  String get settingsNotifications;

  /// No description provided for @notifyThreshold.
  ///
  /// In ko, this message translates to:
  /// **'사용량 알림'**
  String get notifyThreshold;

  /// No description provided for @notifyThresholdDesc.
  ///
  /// In ko, this message translates to:
  /// **'한도를 {pct}% 이상 쓰면 알려드려요'**
  String notifyThresholdDesc(String pct);

  /// No description provided for @notifyReset.
  ///
  /// In ko, this message translates to:
  /// **'초기화 알림'**
  String get notifyReset;

  /// No description provided for @notifyResetDesc.
  ///
  /// In ko, this message translates to:
  /// **'절반 넘게 쓴 한도가 초기화되면 알려드려요'**
  String get notifyResetDesc;

  /// No description provided for @notifyLogoutNote.
  ///
  /// In ko, this message translates to:
  /// **'로그인이 풀리면 항상 알려드려요'**
  String get notifyLogoutNote;

  /// No description provided for @statusNotif.
  ///
  /// In ko, this message translates to:
  /// **'알림창에 사용량 표시'**
  String get statusNotif;

  /// No description provided for @statusNotifDesc.
  ///
  /// In ko, this message translates to:
  /// **'알림창을 내리면 연결된 서비스의 사용량이 항상 보여요. 끄면 사라져요.'**
  String get statusNotifDesc;

  /// No description provided for @widgetGuide.
  ///
  /// In ko, this message translates to:
  /// **'위젯 설정 방법'**
  String get widgetGuide;

  /// No description provided for @connectedServices.
  ///
  /// In ko, this message translates to:
  /// **'계정 · 로그아웃'**
  String get connectedServices;

  /// No description provided for @statusConnected.
  ///
  /// In ko, this message translates to:
  /// **'연결됨'**
  String get statusConnected;

  /// No description provided for @statusNotConnected.
  ///
  /// In ko, this message translates to:
  /// **'연결 안 됨'**
  String get statusNotConnected;

  /// No description provided for @statusLoggedOut.
  ///
  /// In ko, this message translates to:
  /// **'로그인 풀림'**
  String get statusLoggedOut;

  /// No description provided for @disconnect.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃'**
  String get disconnect;

  /// No description provided for @connect.
  ///
  /// In ko, this message translates to:
  /// **'연결'**
  String get connect;

  /// No description provided for @disconnectConfirmTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service}에서 로그아웃할까요?'**
  String disconnectConfirmTitle(String service);

  /// No description provided for @disconnectConfirmBody.
  ///
  /// In ko, this message translates to:
  /// **'이 폰에 저장된 로그인 정보와 사용 기록이 삭제돼요.'**
  String get disconnectConfirmBody;

  /// No description provided for @cancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get cancel;

  /// No description provided for @info.
  ///
  /// In ko, this message translates to:
  /// **'정보'**
  String get info;

  /// No description provided for @privacyPolicy.
  ///
  /// In ko, this message translates to:
  /// **'개인정보처리방침'**
  String get privacyPolicy;

  /// No description provided for @disclaimerTitle.
  ///
  /// In ko, this message translates to:
  /// **'비공식 앱 고지'**
  String get disclaimerTitle;

  /// No description provided for @version.
  ///
  /// In ko, this message translates to:
  /// **'버전'**
  String get version;

  /// No description provided for @madeBy.
  ///
  /// In ko, this message translates to:
  /// **'만든 사람 · {channel}'**
  String madeBy(String channel);

  /// No description provided for @watchOnYoutube.
  ///
  /// In ko, this message translates to:
  /// **'유튜브에서 보기'**
  String get watchOnYoutube;

  /// No description provided for @disclaimerBody.
  ///
  /// In ko, this message translates to:
  /// **'이 앱은 Anthropic(Claude), OpenAI(ChatGPT), Google(Gemini), xAI(Grok)가 만들거나 보증한 앱이 아닙니다.\n\n사용량은 각 서비스 웹사이트가 내부적으로 쓰는 정보를 읽어 보여주며, 서비스 측 변경으로 언제든 표시가 멈추거나 달라질 수 있습니다.\n\n표시되는 수치는 참고용이며, 정확한 한도는 각 서비스에서 확인해 주세요.'**
  String get disclaimerBody;

  /// No description provided for @privacyBody.
  ///
  /// In ko, this message translates to:
  /// **'수집하는 정보: 없음. 이 앱은 개발자 서버가 없고, 어떤 정보도 개발자나 제3자에게 보내지 않습니다.\n\n로그인: 로그인은 앱 안에 띄운 각 서비스(claude.ai·chatgpt.com·gemini.google.com·grok.com)의 공식 로그인 화면에서 이루어집니다. 앱은 아이디나 비밀번호를 읽거나 저장하지 않습니다.\n\n기기에 저장하는 정보: 로그인 세션(쿠키)은 Android Keystore로 암호화해 이 폰에만 저장하고, 백업에서 제외합니다. Gemini·Grok 로그인 상태는 앱 안 웹 화면의 앱 전용 저장소에만 남습니다. 사용률 기록은 35일 동안 이 폰에 보관한 뒤 자동으로 지웁니다.\n\n통신하는 곳: claude.ai, chatgpt.com, gemini.google.com, grok.com(로그인한 서비스만, 사용량·요금제 조회만, 대화 내용은 읽지 않음), 그리고 서비스 주소 변경에 대비한 설정 파일(사용자 정보 없음)뿐입니다.\n\n광고·분석·크래시 리포트 도구를 쓰지 않습니다.\n\n삭제: 설정 > 계정 · 로그아웃에서 로그아웃하거나 앱을 지우면 저장된 정보가 모두 삭제됩니다.'**
  String get privacyBody;

  /// No description provided for @guideStep1Title.
  ///
  /// In ko, this message translates to:
  /// **'위젯 추가'**
  String get guideStep1Title;

  /// No description provided for @guideStep1Body.
  ///
  /// In ko, this message translates to:
  /// **'홈 화면 빈 곳을 길게 누르고 \'위젯\'에서 이 앱의 Claude 또는 ChatGPT 위젯을 추가하세요.'**
  String get guideStep1Body;

  /// No description provided for @guideStep2Title.
  ///
  /// In ko, this message translates to:
  /// **'스택 만들기'**
  String get guideStep2Title;

  /// No description provided for @guideStep2Body.
  ///
  /// In ko, this message translates to:
  /// **'추가한 위젯을 길게 누르고 \'스택 만들기\'(또는 \'스택 편집\')를 누르세요.'**
  String get guideStep2Body;

  /// No description provided for @guideStep3Title.
  ///
  /// In ko, this message translates to:
  /// **'다른 서비스 추가'**
  String get guideStep3Title;

  /// No description provided for @guideStep3Body.
  ///
  /// In ko, this message translates to:
  /// **'+ 를 눌러 다른 서비스 위젯을 넣으면, 한 자리에서 넘겨 가며 볼 수 있어요.'**
  String get guideStep3Body;

  /// No description provided for @guideNote.
  ///
  /// In ko, this message translates to:
  /// **'삼성 One UI 6 이상 기준이에요. 다른 폰에서는 위젯을 나란히 두세요.'**
  String get guideNote;

  /// No description provided for @notifChannelName.
  ///
  /// In ko, this message translates to:
  /// **'사용량 알림'**
  String get notifChannelName;

  /// No description provided for @notifChannelDesc.
  ///
  /// In ko, this message translates to:
  /// **'한도 도달, 한도 초기화, 로그인 풀림'**
  String get notifChannelDesc;

  /// No description provided for @notifThresholdTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service} {limit} {pct}% 사용'**
  String notifThresholdTitle(String service, String limit, String pct);

  /// No description provided for @notifThresholdBody.
  ///
  /// In ko, this message translates to:
  /// **'{time} 초기화'**
  String notifThresholdBody(String time);

  /// No description provided for @notifResetTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service} {limit}가 초기화됐어요'**
  String notifResetTitle(String service, String limit);

  /// No description provided for @notifLogoutTitle.
  ///
  /// In ko, this message translates to:
  /// **'{service} 로그인이 풀렸어요'**
  String notifLogoutTitle(String service);

  /// No description provided for @notifLogoutBody.
  ///
  /// In ko, this message translates to:
  /// **'다시 로그인해 주세요'**
  String get notifLogoutBody;

  /// No description provided for @widgetNotConnected.
  ///
  /// In ko, this message translates to:
  /// **'앱에서 {service}를 연결하세요'**
  String widgetNotConnected(String service);

  /// No description provided for @widgetFiveHour.
  ///
  /// In ko, this message translates to:
  /// **'5시간'**
  String get widgetFiveHour;

  /// No description provided for @widgetWeekly.
  ///
  /// In ko, this message translates to:
  /// **'주간'**
  String get widgetWeekly;

  /// No description provided for @widgetRunOut.
  ///
  /// In ko, this message translates to:
  /// **'{time}쯤 한도 예상'**
  String widgetRunOut(String time);

  /// No description provided for @tabNow.
  ///
  /// In ko, this message translates to:
  /// **'현재'**
  String get tabNow;

  /// No description provided for @tabPatterns.
  ///
  /// In ko, this message translates to:
  /// **'패턴'**
  String get tabPatterns;

  /// No description provided for @tabHistory.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get tabHistory;

  /// No description provided for @durMinutes.
  ///
  /// In ko, this message translates to:
  /// **'{m}분'**
  String durMinutes(String m);

  /// No description provided for @durHours.
  ///
  /// In ko, this message translates to:
  /// **'{h}시간'**
  String durHours(String h);

  /// No description provided for @durHoursMinutes.
  ///
  /// In ko, this message translates to:
  /// **'{h}시간 {m}분'**
  String durHoursMinutes(String h, String m);

  /// No description provided for @durDays.
  ///
  /// In ko, this message translates to:
  /// **'{d}일'**
  String durDays(String d);

  /// No description provided for @durDaysHours.
  ///
  /// In ko, this message translates to:
  /// **'{d}일 {h}시간'**
  String durDaysHours(String d, String h);

  /// No description provided for @patternsNeedMore.
  ///
  /// In ko, this message translates to:
  /// **'기록이 더 쌓이면 보여드려요'**
  String get patternsNeedMore;

  /// No description provided for @patternsNeedMoreBody.
  ///
  /// In ko, this message translates to:
  /// **'3일 이상 쓰면 요일·시간대 패턴이 보여요. 지금 {days}일째예요.'**
  String patternsNeedMoreBody(String days);

  /// No description provided for @patternsNoUse.
  ///
  /// In ko, this message translates to:
  /// **'기록은 있지만 아직 사용량이 늘어난 적이 없어요.'**
  String get patternsNoUse;

  /// No description provided for @patternsSummary.
  ///
  /// In ko, this message translates to:
  /// **'한눈에 보기'**
  String get patternsSummary;

  /// No description provided for @patternsPeak.
  ///
  /// In ko, this message translates to:
  /// **'가장 많이 쓰는 시간대'**
  String get patternsPeak;

  /// No description provided for @patternsPeakValue.
  ///
  /// In ko, this message translates to:
  /// **'{from}시–{to}시 · 전체의 {pct}%'**
  String patternsPeakValue(String from, String to, String pct);

  /// No description provided for @patternsWeekend.
  ///
  /// In ko, this message translates to:
  /// **'주말과 평일'**
  String get patternsWeekend;

  /// No description provided for @patternsWeekendMore.
  ///
  /// In ko, this message translates to:
  /// **'주말에 하루 {x}배 더 써요'**
  String patternsWeekendMore(String x);

  /// No description provided for @patternsWeekdayMore.
  ///
  /// In ko, this message translates to:
  /// **'평일에 하루 {x}배 더 써요'**
  String patternsWeekdayMore(String x);

  /// No description provided for @patternsWeekendSame.
  ///
  /// In ko, this message translates to:
  /// **'주말과 평일이 비슷해요'**
  String get patternsWeekendSame;

  /// No description provided for @patternsWeekendOnly.
  ///
  /// In ko, this message translates to:
  /// **'주말에만 썼어요'**
  String get patternsWeekendOnly;

  /// No description provided for @patternsWeekdayOnly.
  ///
  /// In ko, this message translates to:
  /// **'평일에만 썼어요'**
  String get patternsWeekdayOnly;

  /// No description provided for @patternsBusiestDay.
  ///
  /// In ko, this message translates to:
  /// **'가장 많이 쓰는 요일'**
  String get patternsBusiestDay;

  /// No description provided for @patternsBusiestDayValue.
  ///
  /// In ko, this message translates to:
  /// **'{day} · 하루 평균 {v}%'**
  String patternsBusiestDayValue(String day, String v);

  /// No description provided for @patternsHeatmap.
  ///
  /// In ko, this message translates to:
  /// **'요일 · 시간대'**
  String get patternsHeatmap;

  /// No description provided for @patternsHeatmapHint.
  ///
  /// In ko, this message translates to:
  /// **'진할수록 많이 쓴 시간이에요. 칸을 누르면 값이 보여요.'**
  String get patternsHeatmapHint;

  /// No description provided for @patternsCell.
  ///
  /// In ko, this message translates to:
  /// **'{day} {hour}시 · {v}%'**
  String patternsCell(String day, String hour, String v);

  /// No description provided for @patternsDaily.
  ///
  /// In ko, this message translates to:
  /// **'요일별 하루 평균'**
  String get patternsDaily;

  /// No description provided for @patternsBasis.
  ///
  /// In ko, this message translates to:
  /// **'{limit}가 늘어난 만큼으로 계산해요 · 최근 {days}일 기록'**
  String patternsBasis(String limit, String days);

  /// No description provided for @range24h.
  ///
  /// In ko, this message translates to:
  /// **'24시간'**
  String get range24h;

  /// No description provided for @range7d.
  ///
  /// In ko, this message translates to:
  /// **'7일'**
  String get range7d;

  /// No description provided for @range30d.
  ///
  /// In ko, this message translates to:
  /// **'30일'**
  String get range30d;

  /// No description provided for @historyTrend.
  ///
  /// In ko, this message translates to:
  /// **'사용량 추이'**
  String get historyTrend;

  /// No description provided for @historyNoData.
  ///
  /// In ko, this message translates to:
  /// **'이 기간에는 기록이 없어요'**
  String get historyNoData;

  /// No description provided for @historyAccuracy.
  ///
  /// In ko, this message translates to:
  /// **'예측이 얼마나 맞았나'**
  String get historyAccuracy;

  /// No description provided for @historyAccuracyLead5h.
  ///
  /// In ko, this message translates to:
  /// **'5시간 한도 · 초기화 2시간 전 예측'**
  String get historyAccuracyLead5h;

  /// No description provided for @historyAccuracyLeadWeek.
  ///
  /// In ko, this message translates to:
  /// **'주간 한도 · 초기화 1일 전 예측'**
  String get historyAccuracyLeadWeek;

  /// No description provided for @historyAccuracyMean.
  ///
  /// In ko, this message translates to:
  /// **'평균 오차 {v}% · 끝난 주기 {n}개'**
  String historyAccuracyMean(String v, String n);

  /// No description provided for @historyAccuracyRow.
  ///
  /// In ko, this message translates to:
  /// **'예측 {p}% → 실제 {a}%'**
  String historyAccuracyRow(String p, String a);

  /// No description provided for @historyAccuracyNone.
  ///
  /// In ko, this message translates to:
  /// **'비교할 기록이 아직 없어요. 주기가 한 번 끝나면 보여드려요.'**
  String get historyAccuracyNone;

  /// No description provided for @historyCycles.
  ///
  /// In ko, this message translates to:
  /// **'주간 기록'**
  String get historyCycles;

  /// No description provided for @historyCyclesNone.
  ///
  /// In ko, this message translates to:
  /// **'주간 한도 기록이 아직 없어요'**
  String get historyCyclesNone;

  /// No description provided for @historyCyclePeak.
  ///
  /// In ko, this message translates to:
  /// **'최고 {pct}%'**
  String historyCyclePeak(String pct);

  /// No description provided for @historyCycleBlocked.
  ///
  /// In ko, this message translates to:
  /// **'한도에 막힌 시간 {dur}'**
  String historyCycleBlocked(String dur);

  /// No description provided for @historyCycleNotBlocked.
  ///
  /// In ko, this message translates to:
  /// **'막힌 적 없음'**
  String get historyCycleNotBlocked;

  /// No description provided for @historyOngoing.
  ///
  /// In ko, this message translates to:
  /// **'진행 중'**
  String get historyOngoing;

  /// No description provided for @historyLocalNote.
  ///
  /// In ko, this message translates to:
  /// **'모든 기록은 이 폰에만 있어요. 35일이 지나면 자동으로 지워져요.'**
  String get historyLocalNote;

  /// No description provided for @rollingLimit.
  ///
  /// In ko, this message translates to:
  /// **'{hours}시간 한도'**
  String rollingLimit(String hours);

  /// No description provided for @bannerGemini.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정으로 로그인하세요. 로그인 정보는 앱 저장소에 따로 보관하지 않아요.'**
  String get bannerGemini;

  /// No description provided for @bannerGrok.
  ///
  /// In ko, this message translates to:
  /// **'평소 쓰던 방법으로 로그인하세요. 로그인 정보는 앱 저장소에 따로 보관하지 않아요.'**
  String get bannerGrok;

  /// No description provided for @demoTry.
  ///
  /// In ko, this message translates to:
  /// **'로그인 없이 둘러보기'**
  String get demoTry;

  /// No description provided for @demoBanner.
  ///
  /// In ko, this message translates to:
  /// **'체험 모드 · 예시 숫자예요'**
  String get demoBanner;

  /// No description provided for @demoExit.
  ///
  /// In ko, this message translates to:
  /// **'끄기'**
  String get demoExit;

  /// No description provided for @demoMode.
  ///
  /// In ko, this message translates to:
  /// **'체험 모드'**
  String get demoMode;

  /// No description provided for @demoModeDesc.
  ///
  /// In ko, this message translates to:
  /// **'로그인 없이 예시 숫자로 모든 화면을 봐요'**
  String get demoModeDesc;

  /// No description provided for @demoAccountsNote.
  ///
  /// In ko, this message translates to:
  /// **'체험 모드를 끄면 계정을 연결하거나 로그아웃할 수 있어요'**
  String get demoAccountsNote;

  /// No description provided for @moreSection.
  ///
  /// In ko, this message translates to:
  /// **'체험 · 추가 서비스'**
  String get moreSection;

  /// No description provided for @experimentalTitle.
  ///
  /// In ko, this message translates to:
  /// **'Gemini · Grok 보기'**
  String get experimentalTitle;

  /// No description provided for @experimentalDesc.
  ///
  /// In ko, this message translates to:
  /// **'앱을 열었을 때만 새로고침돼요. 위젯은 없어요.'**
  String get experimentalDesc;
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
      <String>['en', 'ko'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
