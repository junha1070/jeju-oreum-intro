/*
 * 탐라길 설정 파일 — AI 연결은 여기 한 곳에서만 바꿉니다.
 *
 * 지금은 화면 시험용 "mock" 모드로 켜 둔 상태입니다. 실제 AI가 아니라
 * 규칙 추천을 AI 답 형식으로 흉내 냅니다(문구 끝에 "(시험용 답)").
 * 실제 AI를 쓰려면 provider를 "proxy"로, endpoint를 내 중계 서버 주소로 바꾸세요.
 * 완전히 끄려면 enabled: false, provider: "none"으로 되돌립니다.
 *
 * [중요] 이 파일은 브라우저로 내려가고 GitHub Pages로 공개됩니다.
 * API 키·비밀번호·토큰을 절대 여기에 적지 마세요.
 * AI 모델 호출과 키 보관은 endpoint에 적는 '내 서버(중계 서버)'가 맡습니다.
 */
window.TAMRA_CONFIG = {
  ai: {
    // true로 바꾸면 결과 화면의 「AI 할망에게 물어보기」 버튼이 켜집니다.
    enabled: true,

    // "none"  : 연결 안 함 (기본)
    // "proxy" : endpoint의 중계 서버로 요청을 보냄 (실제 사용)
    // "mock"  : 서버 없이 화면만 시험(규칙 결과로 AI 답 형식을 흉내 냄)
    provider: "mock",

    // provider가 "proxy"일 때 요청을 받을 주소 (예: "https://내-서버/recommend")
    endpoint: "",

    // 중계 서버에 알려 주는 모델 이름(서버가 무시하거나 바꿔도 됨). 비워 두면 서버 기본값.
    model: "",

    // 고정 지시(시스템 프롬프트) 파일 위치. 내용은 이 파일 하나에서만 고칩니다.
    systemPromptPath: "prompts/system-prompt.md",

    // 이 시간(밀리초) 안에 답이 없으면 규칙 추천으로 대신합니다.
    timeoutMs: 15000
  }
};
