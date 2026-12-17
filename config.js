/*
 * 탐라길 설정 파일 — AI 연결은 여기 한 곳에서만 바꿉니다.
 *
 * 지금은 AI를 연결하지 않은 상태(enabled: false)입니다.
 * 이 상태에서는 규칙 추천(docs/추천규칙.md) 결과만 보여 줍니다.
 *
 * [중요] 이 파일은 브라우저로 내려가고 GitHub Pages로 공개됩니다.
 * API 키·비밀번호·토큰을 절대 여기에 적지 마세요.
 * AI 모델 호출과 키 보관은 endpoint에 적는 '내 서버(중계 서버)'가 맡습니다.
 */
window.TAMRA_CONFIG = {
  ai: {
    // true로 바꾸면 결과 화면의 「AI 할망에게 물어보기」 버튼이 켜집니다.
    enabled: false,

    // "none"  : 연결 안 함 (기본)
    // "proxy" : endpoint의 중계 서버로 요청을 보냄 (실제 사용)
    // "mock"  : 서버 없이 화면만 시험(규칙 결과로 AI 답 형식을 흉내 냄)
    provider: "none",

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
