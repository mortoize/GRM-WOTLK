# DKP 및 기본 노트

QDKP2 / GUILDDKP 안전

연결된 alt의 경우, canonical native Officer Note relationship은 bare main name입니다. 자동 재조합 및 속삭임 방지 관계 처리는 보존 남아있다: 인식 QDKP2 페이로드가 보존되고, unsafe/ambiguous notes는 truncated 대신 거부됩니다.

GuildDKP 1.7.78는 전체 N을 소유합니다:<net> B:<gross> 임원 주, 선택적으로 은행을 위한 G. Net/gross 값과 연결 된 소유자 균형은 네이티브 임원 노트 가시성을 허용 할 때 로컬로 해석됩니다. GRM는 텍스트, 변경 균형 또는 은행 마커를 추가하지 않고 Alt 링크로 균형을 변환하거나 이전 잔액을 복원합니다. 방어는 적재된 GuildDKP 없이 작동합니다. 은행 소유권은 자동으로 소유되지 않습니다. DKP 소유권/balance의 GuildDKP 변경을 관리합니다.

Explicit 득점방해, 힘 대량 쓰기 및 롤백은 DKP 보호를 우회할 수 없습니다. 안전한 QDKP2 주요 이름 접두사는 각 페이로드 바이트를 유지하면서만 변경할 수 있습니다. Prefixless/ambiguous 페이로드는 거부되지 않으며 31 바이트에 적합하지 않는 것이 좋습니다. Non-DKP는 프리폼 노트를 스냅샷 후 명시된 편집기 동작으로 교체할 수 있습니다. DKP 번호는 GearScore로 파싱되지 않습니다.

대량 작가, 정상적인 프로필 작가 및 요청 작가는 모든 재 검사 권한을 네이티브 쓰기 전에. 대량 작가는 또한 준비된 값으로 현재 네이티브 노트를 비교하고 concurrent DKP 변경을 과잉하는 대신 stale 항목을 건너 뛸 수 있습니다.

main/alt requests에 대한 기본 임원 메모 변경이 필요한 경우, 작가는 첫 번째 메모를 확인하고 addon 관계를 적용합니다. 프로파일 승인은 기본 구ild Note 전에 수동 fallback을 업데이트 할 수 있습니다. 이 상점은 단일 서버 거래가 아닙니다. 실패하거나 중단 된 쓰기는 검토에 대해보고됩니다. addon state와 실제 주의를 모두 다시 표현합니다.

addon도 로컬 네이티브 포스트 스냅샷을 유지합니다. GRM 시작된 기본 Guild/Officer Note 쓰기 전에, 안전 스냅 샷 생성 (bulk apply create one full pre-apply snapshot). ElvUI 설정 -> 메모 관리 -> 백업을 열고 현재 노트와 함께 스냅 샷을 비교하고 구ild Notes, Officer Notes 또는 둘 다 복원하십시오. 복원은 다른 사전 복원 스냅 샷과 건너뛰기 또는 DKP 보호 노트를 만듭니다. Raw Officer Note/DKP backup 텍스트는 동기화되지 않습니다. 백업은 변경 또는 길드 제거를 할 수 없습니다.
