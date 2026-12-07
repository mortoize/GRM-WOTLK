# 제출하기

SIMPLE 액세서리 모델

읽기
현재 기본 guild 회원은 독자입니다. Readers는 public addon 데이터를 수신하고 공유 데이터를 수정할 수 없습니다.

- 연혁
로그인한 문자는 클라이언트가 Guild Note 또는 Officer Note (CanEditPublicNote / CanEditOfficerNote)를 편집할 수 있는 편집기입니다. 구성 할 별도의 per-feature 편집기 matrix가 없습니다. Rank-flag discovery는 원격 동료를 검증하기 위해만 유지됩니다. 편집기는 roster/main-alt, 태그, 프로필, 과일 노트 관련 작업을 관리 할 수 있으며 소문 요청을 승인합니다.

보호된 부속품
Raid Notes, Private Notes 및 경고를 위한 1개의 구성 가능한 통합 독자 순위 임계 값이 있습니다. 임계 값이 보호된 읽는 접근을 Readers에 부여합니다. 편집기는 항상 문턱에 관계없이 read/write 액세스를 보호했습니다.

어떤 본래 Guild/Officer Note 편집기는 보호한 문턱, inactivity 문턱 및 주요 크랭크 -> Alt-rank mapping를 바꾸골. inactivity 임계 값은 공유된 길드 설정이며, 기본값은 3 개월이고 1-24 30 일 개월을 받아들입니다. Main/alt 관계는 절대 권한을 부여하지 않습니다.

메인 -> ALT RANK MATRIX
각 기본 구급 순위는 메인 또는 대상 Alt 등급에 매칭할 수 없습니다. 예 : 임원 -> 임원 Alt, 레이더 -> Alt. 매핑은 Main-eligibility 규칙이며, 연결된 alts의 원어민 순위입니다.

자동 순위 집행은 로컬 실행기 설정입니다. 그것은 한 번에 네이티브 순위 단계를 이동하고 그 정확한 네이티브 순위를 기다리고 있습니다. acknowledgment, 예상치 못한 순위, guild/rank 목록 변경 또는 권한 손실 정지 실행 기본 명령을 반복하지 않고. 주요 순위 자체는 자동 변경되지 않습니다.

대상 순위를 선택하십시오 ... 문자 메뉴에서 자동 Alt toggle의 독립적으로 명시된 다중 단계 변경에 대한 드롭 다운을 엽니 다. 나머지 단계를 취소합니다. 자체, 과일 마스터 전송 및 기본 권위를 초과하는 대상은 제외됩니다. mapping과는 달리 명시된 Alt target은 로컬 예외를 만듭니다. 자동 Alt 매핑을 제거하십시오. Main/mapping/rank 구조로 변경하십시오. 1개의 자동적인 executor를 사용하십시오: 예외는 동기화되지 않습니다.

Native writes는 로컬 guild-write 스위치와 실행 시간에 실제 Blizzard 권한을 요구합니다.
