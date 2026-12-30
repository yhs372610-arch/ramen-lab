# 라면연구소 (Ramen Lab)

라면 레시피를 등록하고 공유하는 풀스택 앱입니다. Flutter 클라이언트가 Spring Boot REST API와 통신하고, 데이터는 MySQL에 저장합니다.

## 주요 기능

- 레시피 목록 조회, 등록, 수정, 삭제
- 레시피 상세 화면
- 제목·작성자·설명 통합 검색 (클라이언트 필터링)
- 로딩, 오류, 빈 목록 상태별 화면과 다시 시도
- 좋아요 토글 (현재는 앱 메모리에만 유지)

## 기술 스택

| 영역 | 기술 |
| --- | --- |
| 클라이언트 | Flutter, Dart, Dio |
| 서버 | Java 21, Spring Boot 4, Spring Data JPA, Spring Security, Lombok |
| 데이터베이스 | MySQL |

## 구조

```mermaid
flowchart LR
    UI["Flutter 화면<br/>pages · widgets"] --> S["RecipeService<br/>Dio"]
    S -->|"REST / JSON"| C[RecipeController]
    C --> RS[RecipeService]
    RS --> R["RecipeRepository<br/>JPA"]
    R --> DB[(MySQL)]
```

```text
app/lib/
  models/      응답(Recipe)과 요청(RecipeRequest) 모델
  services/    API 통신
  pages/       목록, 상세 화면
  widgets/     레시피 카드, 등록·수정 폼
server/src/main/java/.../
  controller/  REST 엔드포인트
  service/     비즈니스 로직과 입력값 검증
  repository/  데이터 접근
  entity/ dto/ config/
```

## 구현 포인트

- **변경 요청 공통 처리**: 등록·수정·삭제를 `_runMutation` 하나로 모아 중복 요청 방지, 진행 표시, 목록 갱신, 오류 안내를 같은 방식으로 처리합니다. ([recipe_page.dart](app/lib/pages/recipe_page.dart))
- **양쪽 입력 검증**: 앱 폼에서 먼저 검증하고, 서버에서도 필수값·길이·조리 시간을 다시 검증해 잘못된 요청에 400을 반환합니다. ([RecipeService.java](server/src/main/java/com/example/flutter_project_server/service/RecipeService.java))
- **상태 코드별 안내**: 400, 404, 500과 연결 실패를 구분해 사용자에게 다른 메시지를 보여줍니다.
- **비동기 안전성**: 비동기 작업 뒤 `mounted`를 확인해 사라진 화면의 상태를 변경하지 않습니다.

## API

| 메서드 | 경로 | 설명 | 성공 응답 |
| --- | --- | --- | --- |
| GET | `/api/recipes` | 전체 조회 | 200 |
| GET | `/api/recipes/{id}` | 상세 조회 | 200 |
| POST | `/api/recipes` | 등록 | 201 |
| PUT | `/api/recipes/{id}` | 수정 | 200 |
| DELETE | `/api/recipes/{id}` | 삭제 | 204 |

## 실행 방법

필요한 도구: Flutter (Dart 3.14.2 이상), JDK 21, MySQL

1. 데이터베이스를 만듭니다. 테이블은 서버 실행 시 자동으로 생성됩니다.

   ```sql
   CREATE DATABASE myeon_lab;
   ```

2. DB 비밀번호를 환경 변수로 지정하고 서버를 실행합니다. 필요하면 `DB_URL`, `DB_USERNAME`(기본값 `root`)도 지정할 수 있습니다.

   ```bash
   cd server
   export DB_PASSWORD=비밀번호      # PowerShell: $env:DB_PASSWORD="비밀번호"
   sh gradlew bootRun               # Windows: .\gradlew.bat bootRun
   ```

3. 앱을 웹으로 실행합니다. 서버 CORS 설정에 맞춰 5173 포트를 사용해야 합니다.

   ```bash
   cd app
   flutter pub get
   flutter run -d chrome --web-port 5173
   ```

앱 테스트는 `app`에서 `flutter test`로 실행합니다.

## 현재 한계와 개선 계획

- 로그인이 없어 누구나 레시피를 수정·삭제할 수 있습니다. 인증과 작성자 권한 확인을 추가할 예정입니다.
- 좋아요가 서버에 저장되지 않습니다. 사용자별 좋아요 API가 필요합니다.
- API 주소가 `localhost`로 고정되어 있어 배포 환경별 설정 분리가 필요합니다.
- 데이터가 늘어날 경우를 대비해 서버 검색과 페이지네이션이 필요합니다.
