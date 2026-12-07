# 업그레이드 및 문제 해결

ELVUI_GRM을 업그레이드

게임을 종료하고 SavedVariables를 다시 완료 addon 폴더를 교체하기 전에. 보존 GRM335DB 및 GRM335CharDB; schema 1, 프로토콜 2, Guild Setup V6 및 편집 가능한 버전-2 JSON은 변경되지 않습니다. Local rule/date/exception 테이블은 기존 데이터를 재설정하지 않고 추가됩니다. DKP 보호를 위한 모든 임원 주 작가를 격상시키십시오; 오래된 클라이언트는 새로운 감시를 실행하지 않습니다.

다른 폴더에 addon의 두 사본을 실행하지 마십시오. 완전한 ElvUI_GRM 폴더를 대체합니다. 모든 보호 데이터 피어는 호환 프로토콜-2 릴리스를 실행해야합니다. 프로토콜 2 의도적으로 프로토콜 1로 돌아 가지 않습니다.

어떤 기본 Guild/Officer Note 편집기는 Guild Setup을 관리 할 수 있습니다. 저자화는 간단합니다: 편집자는 항상 보호한 접근이 있고 1개의 포함한 문턱은 독자에게 보호된 읽힌 접근을 확장합니다. 공유된 Main-rank -> Alt-rank matrix는 동일한 편집기 소유 정책에 남아 있습니다. 이전 정책은 편집기에 의해 V6로 마이그레이션됩니다. V6는 Main-rank -> Alt-rank mapping을 유지하면서 공유 inactivity 임계값을 추가합니다. V5 매핑 및 보호 보행자 임계 값은 순위 이름이 안전하게 식별 될 수있는 곳을 보존합니다. 제거 또는 주변 항목은 추측 대신 자격이되지 않습니다.

제품특징
동료 없음: 동일한 길드를 확인, 둘 다 클라이언트에 동일한 호환이 되는 해제, 완전한 roster 및 활성화 동기화. Public guild-chat Delivery는 Server/native guild-chat 행동에 따라 달라질 수 있습니다.

개인 데이터 없음 : 실제 로그 인 문자 순위, policy/rank 목록 상태 및 관련 읽기 규칙을 확인하십시오. Main/alt 링크는 권한으로 계산하지 않습니다.

주 또는 점수를 끄는: 읽기 쉬운 주의 증거 또는 들어오는 GRM 동기화를 검사하십시오. 점수를 들어, InspectData 스냅 샷 및 GearLensScore를 확인한 후 수신 가능한 문자를 검사합니다.

승인되지 않음 : 소유자, 검증, 기본, 클래스 유효 프로필, addon 편집 기능 및 네이티브 노트 권리를 확인하십시오. 요청 결과를 읽으십시오; 실패한 기본 쓰기는 장님으로 반복되지 않습니다.

응용 프로그램 중 재로드 : 요청은 검토가됩니다. addon 관계 및 실제적인 Blizzard 주의를 resubmitting 전에 검사하십시오.

Version-1 raw snapshot JSON import는 의도적으로 사용되지 않습니다. Version-2 editable JSON 및 Original SavedVariables 업그레이드 경로가 지원됩니다. Viewers Export only readable field; 보호된 필드는 파괴적인 빈 패치로 수출되지 않습니다.

이 패키지는 자동화 된 모조 테스트, 게임의 온열 인증. GM/officer, 레이더 뷰어 및 일반 회원과 함께 테스트합니다.
