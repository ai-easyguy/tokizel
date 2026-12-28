// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get tagline => 'Claude · ChatGPT · Gemini · Grok 사용량을 한눈에';

  @override
  String get promiseLocal => '로그인 정보는 이 폰에만 저장돼요';

  @override
  String get promiseNoServer => '개발자 서버가 없고, 대화 내용은 읽지 않아요';

  @override
  String get promiseFree => '광고 없이 무료예요';

  @override
  String get disclaimerCheck =>
      '이 앱은 Anthropic·OpenAI·Google·xAI의 공식 앱이 아니며, 서비스 측 변경으로 작동이 멈출 수 있음을 이해합니다.';

  @override
  String get start => '시작하기';

  @override
  String connectTitle(String service) {
    return '$service 연결하기';
  }

  @override
  String get connectBody => '평소처럼 로그인만 하면 5시간·주간 사용량을 보여드려요.';

  @override
  String get connectBodyGrok => '평소처럼 로그인만 하면 남은 질문 수를 보여드려요.';

  @override
  String get connectButton => '로그인';

  @override
  String loginTitle(String service) {
    return '$service 로그인';
  }

  @override
  String get loginCheck => '로그인 확인';

  @override
  String get loginDiag => '진단 정보';

  @override
  String get loginDiagHint =>
      '로그인이 막히면 아래 내용을 복사해서 보내 주세요. 접속한 주소와 단계만 적혀 있고, 아이디·비밀번호 같은 계정 정보는 들어 있지 않아요.';

  @override
  String get loginDiagCopy => '복사';

  @override
  String get loginDiagCopied => '복사했어요';

  @override
  String get loginChecking => '로그인 확인 중…';

  @override
  String get loginFailed => '로그인을 확인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get loginNotFinished => '아직 로그인 중이에요. 로그인을 끝까지 마친 뒤 눌러 주세요.';

  @override
  String get loginDone => '연결됐어요';

  @override
  String get bannerClaude =>
      'Google로 가입했어도 같은 Gmail 주소를 이메일 칸에 넣고 \'이메일로 계속\' → 메일로 받은 코드로 로그인할 수 있어요.';

  @override
  String get bannerChatgpt =>
      'Google 로그인이 막히면 같은 Gmail 주소를 이메일 칸에 넣고 이메일 코드로 로그인하세요.';

  @override
  String get loggedOutTitle => '로그인이 풀렸어요';

  @override
  String loggedOutBody(String service) {
    return '$service에 다시 로그인하면 사용량을 계속 보여드려요.';
  }

  @override
  String get relogin => '다시 로그인';

  @override
  String planBadge(String plan) {
    return '$plan 구독 중';
  }

  @override
  String get fiveHourLimit => '5시간 한도';

  @override
  String get weeklyLimit => '주간 한도';

  @override
  String get otherLimit => '기타 한도';

  @override
  String modelLimitShare(String model, String pct) {
    return '$model · 주간 한도의 최대 $pct%';
  }

  @override
  String modelLimit(String model) {
    return '$model · 주간 한도';
  }

  @override
  String get levelOk => '여유';

  @override
  String get levelMid => '보통';

  @override
  String get levelWarn => '주의';

  @override
  String get levelDanger => '소진';

  @override
  String resetAt(String time) {
    return '$time 초기화';
  }

  @override
  String projected(String pct) {
    return '예상 $pct%';
  }

  @override
  String get paceSlow => '적정 속도보다 느려요 — 여유 있음';

  @override
  String get paceOnTrack => '적정 속도예요';

  @override
  String get paceFast => '적정 속도보다 빨라요';

  @override
  String paceRunOut(String time) {
    return '적정 속도보다 빨라요 — $time쯤 소진 예상';
  }

  @override
  String exhausted(String time) {
    return '소진됨 · $time에 다시 쓸 수 있어요';
  }

  @override
  String get exhaustedNoTime => '소진됨';

  @override
  String lastRefreshed(String time) {
    return '마지막 새로고침 $time';
  }

  @override
  String get staleNote => '업데이트 안 됨';

  @override
  String get cannotLoad => '지금은 불러올 수 없어요';

  @override
  String get justUpdated => '방금 새로고침했어요. 10초 뒤에 다시 시도해 주세요.';

  @override
  String get serviceDisabled => '이 서비스는 잠시 사용할 수 없어요';

  @override
  String get noDataYet => '아직 사용량을 불러오지 못했어요. 아래로 당겨 새로고침해 보세요.';

  @override
  String get refresh => '새로고침';

  @override
  String get settings => '설정';

  @override
  String get updateRequired => '새 버전이 있어요. 스토어에서 업데이트해 주세요.';

  @override
  String get settingsTheme => '테마';

  @override
  String get themeSystem => '시스템';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get settingsNotifications => '알림';

  @override
  String get notifyThreshold => '사용량 알림';

  @override
  String notifyThresholdDesc(String pct) {
    return '한도를 $pct% 이상 쓰면 알려드려요';
  }

  @override
  String get notifyReset => '초기화 알림';

  @override
  String get notifyResetDesc => '절반 넘게 쓴 한도가 초기화되면 알려드려요';

  @override
  String get notifyLogoutNote => '로그인이 풀리면 항상 알려드려요';

  @override
  String get statusNotif => '알림창에 사용량 표시';

  @override
  String get statusNotifDesc => '알림창을 내리면 연결된 서비스의 사용량이 항상 보여요. 끄면 사라져요.';

  @override
  String get widgetGuide => '위젯 설정 방법';

  @override
  String get connectedServices => '계정 · 로그아웃';

  @override
  String get statusConnected => '연결됨';

  @override
  String get statusNotConnected => '연결 안 됨';

  @override
  String get statusLoggedOut => '로그인 풀림';

  @override
  String get disconnect => '로그아웃';

  @override
  String get connect => '연결';

  @override
  String disconnectConfirmTitle(String service) {
    return '$service에서 로그아웃할까요?';
  }

  @override
  String get disconnectConfirmBody => '이 폰에 저장된 로그인 정보와 사용 기록이 삭제돼요.';

  @override
  String get cancel => '취소';

  @override
  String get info => '정보';

  @override
  String get privacyPolicy => '개인정보처리방침';

  @override
  String get disclaimerTitle => '비공식 앱 고지';

  @override
  String get version => '버전';

  @override
  String madeBy(String channel) {
    return '만든 사람 · $channel';
  }

  @override
  String get watchOnYoutube => '유튜브에서 보기';

  @override
  String get disclaimerBody =>
      '이 앱은 Anthropic(Claude), OpenAI(ChatGPT), Google(Gemini), xAI(Grok)가 만들거나 보증한 앱이 아닙니다.\n\n사용량은 각 서비스 웹사이트가 내부적으로 쓰는 정보를 읽어 보여주며, 서비스 측 변경으로 언제든 표시가 멈추거나 달라질 수 있습니다.\n\n표시되는 수치는 참고용이며, 정확한 한도는 각 서비스에서 확인해 주세요.';

  @override
  String get privacyBody =>
      '수집하는 정보: 없음. 이 앱은 개발자 서버가 없고, 어떤 정보도 개발자나 제3자에게 보내지 않습니다.\n\n로그인: 로그인은 앱 안에 띄운 각 서비스(claude.ai·chatgpt.com·gemini.google.com·grok.com)의 공식 로그인 화면에서 이루어집니다. 앱은 아이디나 비밀번호를 읽거나 저장하지 않습니다.\n\n기기에 저장하는 정보: 로그인 세션(쿠키)은 Android Keystore로 암호화해 이 폰에만 저장하고, 백업에서 제외합니다. Gemini·Grok 로그인 상태는 앱 안 웹 화면의 앱 전용 저장소에만 남습니다. 사용률 기록은 35일 동안 이 폰에 보관한 뒤 자동으로 지웁니다.\n\n통신하는 곳: claude.ai, chatgpt.com, gemini.google.com, grok.com(로그인한 서비스만, 사용량·요금제 조회만, 대화 내용은 읽지 않음), 그리고 서비스 주소 변경에 대비한 설정 파일(사용자 정보 없음)뿐입니다.\n\n광고·분석·크래시 리포트 도구를 쓰지 않습니다.\n\n삭제: 설정 > 계정 · 로그아웃에서 로그아웃하거나 앱을 지우면 저장된 정보가 모두 삭제됩니다.';

  @override
  String get guideStep1Title => '위젯 추가';

  @override
  String get guideStep1Body =>
      '홈 화면 빈 곳을 길게 누르고 \'위젯\'에서 이 앱의 Claude 또는 ChatGPT 위젯을 추가하세요.';

  @override
  String get guideStep2Title => '스택 만들기';

  @override
  String get guideStep2Body => '추가한 위젯을 길게 누르고 \'스택 만들기\'(또는 \'스택 편집\')를 누르세요.';

  @override
  String get guideStep3Title => '다른 서비스 추가';

  @override
  String get guideStep3Body => '+ 를 눌러 다른 서비스 위젯을 넣으면, 한 자리에서 넘겨 가며 볼 수 있어요.';

  @override
  String get guideNote => '삼성 One UI 6 이상 기준이에요. 다른 폰에서는 위젯을 나란히 두세요.';

  @override
  String get notifChannelName => '사용량 알림';

  @override
  String get notifChannelDesc => '한도 도달, 한도 초기화, 로그인 풀림';

  @override
  String notifThresholdTitle(String service, String limit, String pct) {
    return '$service $limit $pct% 사용';
  }

  @override
  String notifThresholdBody(String time) {
    return '$time 초기화';
  }

  @override
  String notifResetTitle(String service, String limit) {
    return '$service $limit가 초기화됐어요';
  }

  @override
  String notifLogoutTitle(String service) {
    return '$service 로그인이 풀렸어요';
  }

  @override
  String get notifLogoutBody => '다시 로그인해 주세요';

  @override
  String widgetNotConnected(String service) {
    return '앱에서 $service를 연결하세요';
  }

  @override
  String get widgetFiveHour => '5시간';

  @override
  String get widgetWeekly => '주간';

  @override
  String widgetRunOut(String time) {
    return '$time쯤 한도 예상';
  }

  @override
  String get tabNow => '현재';

  @override
  String get tabPatterns => '패턴';

  @override
  String get tabHistory => '기록';

  @override
  String durMinutes(String m) {
    return '$m분';
  }

  @override
  String durHours(String h) {
    return '$h시간';
  }

  @override
  String durHoursMinutes(String h, String m) {
    return '$h시간 $m분';
  }

  @override
  String durDays(String d) {
    return '$d일';
  }

  @override
  String durDaysHours(String d, String h) {
    return '$d일 $h시간';
  }

  @override
  String get patternsNeedMore => '기록이 더 쌓이면 보여드려요';

  @override
  String patternsNeedMoreBody(String days) {
    return '3일 이상 쓰면 요일·시간대 패턴이 보여요. 지금 $days일째예요.';
  }

  @override
  String get patternsNoUse => '기록은 있지만 아직 사용량이 늘어난 적이 없어요.';

  @override
  String get patternsSummary => '한눈에 보기';

  @override
  String get patternsPeak => '가장 많이 쓰는 시간대';

  @override
  String patternsPeakValue(String from, String to, String pct) {
    return '$from시–$to시 · 전체의 $pct%';
  }

  @override
  String get patternsWeekend => '주말과 평일';

  @override
  String patternsWeekendMore(String x) {
    return '주말에 하루 $x배 더 써요';
  }

  @override
  String patternsWeekdayMore(String x) {
    return '평일에 하루 $x배 더 써요';
  }

  @override
  String get patternsWeekendSame => '주말과 평일이 비슷해요';

  @override
  String get patternsWeekendOnly => '주말에만 썼어요';

  @override
  String get patternsWeekdayOnly => '평일에만 썼어요';

  @override
  String get patternsBusiestDay => '가장 많이 쓰는 요일';

  @override
  String patternsBusiestDayValue(String day, String v) {
    return '$day · 하루 평균 $v%';
  }

  @override
  String get patternsHeatmap => '요일 · 시간대';

  @override
  String get patternsHeatmapHint => '진할수록 많이 쓴 시간이에요. 칸을 누르면 값이 보여요.';

  @override
  String patternsCell(String day, String hour, String v) {
    return '$day $hour시 · $v%';
  }

  @override
  String get patternsDaily => '요일별 하루 평균';

  @override
  String patternsBasis(String limit, String days) {
    return '$limit가 늘어난 만큼으로 계산해요 · 최근 $days일 기록';
  }

  @override
  String get range24h => '24시간';

  @override
  String get range7d => '7일';

  @override
  String get range30d => '30일';

  @override
  String get historyTrend => '사용량 추이';

  @override
  String get historyNoData => '이 기간에는 기록이 없어요';

  @override
  String get historyAccuracy => '예측이 얼마나 맞았나';

  @override
  String get historyAccuracyLead5h => '5시간 한도 · 초기화 2시간 전 예측';

  @override
  String get historyAccuracyLeadWeek => '주간 한도 · 초기화 1일 전 예측';

  @override
  String historyAccuracyMean(String v, String n) {
    return '평균 오차 $v% · 끝난 주기 $n개';
  }

  @override
  String historyAccuracyRow(String p, String a) {
    return '예측 $p% → 실제 $a%';
  }

  @override
  String get historyAccuracyNone => '비교할 기록이 아직 없어요. 주기가 한 번 끝나면 보여드려요.';

  @override
  String get historyCycles => '주간 기록';

  @override
  String get historyCyclesNone => '주간 한도 기록이 아직 없어요';

  @override
  String historyCyclePeak(String pct) {
    return '최고 $pct%';
  }

  @override
  String historyCycleBlocked(String dur) {
    return '한도에 막힌 시간 $dur';
  }

  @override
  String get historyCycleNotBlocked => '막힌 적 없음';

  @override
  String get historyOngoing => '진행 중';

  @override
  String get historyLocalNote => '모든 기록은 이 폰에만 있어요. 35일이 지나면 자동으로 지워져요.';

  @override
  String rollingLimit(String hours) {
    return '$hours시간 한도';
  }

  @override
  String get bannerGemini => 'Google 계정으로 로그인하세요. 로그인 정보는 앱 저장소에 따로 보관하지 않아요.';

  @override
  String get bannerGrok => '평소 쓰던 방법으로 로그인하세요. 로그인 정보는 앱 저장소에 따로 보관하지 않아요.';

  @override
  String get demoTry => '로그인 없이 둘러보기';

  @override
  String get demoBanner => '체험 모드 · 예시 숫자예요';

  @override
  String get demoExit => '끄기';

  @override
  String get demoMode => '체험 모드';

  @override
  String get demoModeDesc => '로그인 없이 예시 숫자로 모든 화면을 봐요';

  @override
  String get demoAccountsNote => '체험 모드를 끄면 계정을 연결하거나 로그아웃할 수 있어요';

  @override
  String get moreSection => '체험 · 추가 서비스';

  @override
  String get experimentalTitle => 'Gemini · Grok 보기';

  @override
  String get experimentalDesc => '앱을 열었을 때만 새로고침돼요. 위젯은 없어요.';
}
