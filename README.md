# 면연구소 (Ramen Lab)

라면 레시피를 사진과 함께 공유하는 웹 앱으로, 개인 프로젝트입니다. Flutter 화면, Spring Boot REST API, MySQL로 구성했고, **로그인한 회원의 권한과 동시 요청에서도 데이터가 어긋나지 않는 것**에 집중했습니다.

![Java](https://img.shields.io/badge/Java-21-437291) ![Spring Boot](https://img.shields.io/badge/Spring_Boot-4.2-6DB33F?logo=springboot&logoColor=white) ![MySQL](https://img.shields.io/badge/MySQL-4479A1?logo=mysql&logoColor=white) ![Flutter](https://img.shields.io/badge/Flutter-Web-02569B?logo=flutter&logoColor=white)

> **동시 좋아요 20건: 수정 전 8~15건 실패 → 수정 후 모두 성공**
> MySQL 교착 상태를 테스트로 재현하고 로그로 원인을 찾아 해결했습니다. [해결 과정 보기](#문제-해결)

![레시피 목록](docs/images/list.png)

## 주요 기능

### 레시피 검색

제목이나 작성자 이름을 입력하면 서버에서 검색해 결과를 보여줍니다.

<img src="docs/images/search.gif" width="720" alt="김치와 작성자 이름으로 레시피를 검색하는 화면">

### 사진과 레시피 등록

사진을 미리 확인한 뒤 등록할 수 있습니다. 정해진 형식으로 적으면 재료와 조리 순서를 나눠 보여줍니다.

<img src="docs/images/create.gif" width="720" alt="사진을 고르고 레시피를 등록한 뒤 상세 화면을 여는 과정">

### 좋아요와 댓글

좋아요는 회원마다 한 번만 반영되고, 댓글은 상세 화면에서 바로 남길 수 있습니다.

<img src="docs/images/comment.gif" width="720" alt="좋아요를 누르고 댓글을 작성하는 과정">

### 작성자 권한

같은 글을 두 회원으로 본 화면입니다. 각자 자기 댓글에만 수정·삭제 버튼이 보입니다. 버튼을 숨기는 데 그치지 않고, 서버도 다른 회원의 수정·삭제 요청을 403으로 거절합니다.

| 회원 A로 로그인 | 회원 B로 로그인 |
| --- | --- |
| <img src="docs/images/mobile-comments-a.png" width="300" alt="회원 A의 댓글에만 수정·삭제 버튼 표시"> | <img src="docs/images/mobile-comments-b.png" width="300" alt="회원 B의 댓글에만 수정·삭제 버튼 표시"> |

화면 속 음식 사진은 시연용 AI 이미지입니다.

## 기술 스택

| 영역 | 기술 |
| --- | --- |
| 화면 | Flutter Web, Dart, Dio |
| 서버 | Java 21, Spring Boot 4.2, Spring Security, Spring Data JPA, Lombok |
| 데이터베이스 | MySQL |
| 테스트 | Flutter Test, Python 통합 테스트 |

## 핵심 구현

| 주제 | 구현 |
| --- | --- |
| 인증 | Spring Security 세션 로그인, BCrypt 해시, 쓰기 요청 CSRF 검사 |
| 권한 | 닉네임이 아닌 회원 PK로 작성자 확인, 401·403·404 구분 |
| 좋아요 | `(recipe_id, member_id)` UNIQUE와 쓰기 잠금으로 중복과 합계 오차 방지 |
| 사진 | 실제 파일 형식 검사, 재인코딩, DB 트랜잭션 결과에 맞춘 파일 정리 |
| 댓글·검색 | 작성자만 댓글 수정·삭제, 제목·작성자 서버 검색 |

## 구조

```mermaid
flowchart LR
    UI["Flutter Web<br/>pages · widgets"] --> S["services<br/>Dio + 세션 쿠키"]
    S -->|"REST / JSON<br/>X-CSRF-TOKEN"| SEC[Spring Security]
    SEC --> C[Controller]
    C --> SV[Service]
    SV --> R["Repository<br/>Spring Data JPA"]
    R --> DB[(MySQL)]
    SV --> F[("사진 폴더")]
```

```mermaid
erDiagram
    users ||--o{ recipes : "작성"
    users ||--o{ comments : "작성"
    users ||--o{ recipe_likes : "누름"
    recipes ||--o{ comments : "글 삭제 시 함께 삭제"
    recipes ||--o{ recipe_likes : "글 삭제 시 함께 삭제"
    users {
        bigint id PK
        varchar username UK
        varchar password_hash
        varchar nickname
    }
    recipes {
        bigint id PK
        bigint member_id FK
        varchar title
        text description
        int cooking_time
        varchar image_key
        int likes
    }
    comments {
        bigint id PK
        bigint recipe_id FK
        bigint member_id FK
        varchar content
    }
    recipe_likes {
        bigint id PK
        bigint recipe_id FK
        bigint member_id FK
    }
```

## 문제 해결

### 1. 동시에 좋아요를 누르면 일부 요청이 500으로 실패

- **증상**: 회원 20명이 같은 글에 동시에 좋아요를 누르는 테스트에서 실행에 따라 8~15건이 500으로 실패했습니다. 외래키가 없는 DB에서는 재현되지 않았습니다.
- **원인**: 서버 로그에서 MySQL `Deadlock found`를 확인했습니다. `recipe_likes`에 행을 추가하면 외래키 검사 때문에 `recipes` 행에 공유 잠금이 걸립니다. 여러 요청이 이 잠금을 쥔 채 같은 행의 `likes`를 수정하려고 서로를 기다렸습니다.
- **해결**: 좋아요 처리 시작 시 레시피 행을 `PESSIMISTIC_WRITE`로 조회해, 같은 글에 대한 요청이 순서대로 처리되게 했습니다.
- **결과**: 같은 테스트를 두 번 실행해 모두 20건 성공했고, 합계도 정확히 20 늘었습니다.
- **대가**: 같은 글에 대한 좋아요는 한 번에 하나씩 처리됩니다. 서로 다른 글끼리는 영향을 주지 않습니다.

[RecipeService.java](server/src/main/java/com/example/flutter_project_server/service/RecipeService.java) · [동시성 테스트](server/e2e/verify.py)

### 2. DB는 롤백되는데 사진 파일은 롤백되지 않음

- **문제**: 사진 교체 중 DB 저장이 실패하면 새 파일이 남고, 이전 파일을 먼저 지우면 되돌릴 수 없습니다.
- **해결**: 트랜잭션 완료 시점에 커밋이면 이전 파일을, 롤백이면 새 파일을 지웁니다. 글을 삭제할 때도 커밋된 뒤에만 파일을 지웁니다.

[RecipeImageStore.java](server/src/main/java/com/example/flutter_project_server/service/RecipeImageStore.java)

### 3. 파일명과 Content-Type만으로는 사진인지 알 수 없음

- **문제**: 두 값은 모두 보내는 쪽이 마음대로 정할 수 있습니다.
- **해결**: 실제 이미지 형식을 확인하고 픽셀을 읽기 전에 해상도를 제한합니다. 통과한 사진은 JPEG로 다시 저장하므로 원본 파일명과 위치 정보가 남지 않습니다.

## API

쓰기 요청에는 `GET /api/auth/csrf`로 받은 토큰을 `X-CSRF-TOKEN` 헤더에 넣어야 합니다.

| 메서드 | 경로 | 설명 | 권한 |
| --- | --- | --- | --- |
| POST | `/api/auth/signup` · `/login` · `/logout` | 가입, 로그인, 로그아웃 | 공개 |
| GET | `/api/auth/me` | 현재 회원 | 로그인 |
| GET | `/api/recipes?q=` · `/api/recipes/{id}` | 목록·검색, 상세 | 공개 |
| POST | `/api/recipes` | 등록 | 로그인 |
| PUT · DELETE | `/api/recipes/{id}` | 수정, 삭제 | 작성자 |
| GET | `/api/recipes/{id}/image` | 사진 조회 | 공개 |
| PUT · DELETE | `/api/recipes/{id}/image` | 사진 등록·교체, 삭제 | 작성자 |
| PUT · DELETE | `/api/recipes/{id}/like` | 좋아요, 취소 | 로그인 |
| GET | `/api/recipes/{id}/comments` | 댓글 목록 | 공개 |
| POST | `/api/recipes/{id}/comments` | 댓글 작성 | 로그인 |
| PUT · DELETE | `/api/recipes/{id}/comments/{commentId}` | 댓글 수정, 삭제 | 댓글 작성자 |

## 실행

필요한 도구: JDK 21, MySQL, Flutter(Dart 3.14.2 이상).

1. MySQL에서 데이터베이스를 만듭니다.

   ```sql
   CREATE DATABASE myeon_lab;
   ```

2. 서버를 실행합니다. 테이블은 자동으로 만들어집니다. `DB_URL`, `DB_USERNAME`(기본값 `root`)도 바꿀 수 있습니다.

   ```bash
   cd server
   export DB_PASSWORD=비밀번호      # PowerShell: $env:DB_PASSWORD="비밀번호"
   sh gradlew bootRun               # Windows: .\gradlew.bat bootRun
   ```

3. 새 DB라면 글을 쓰기 전에 [foreign-keys.sql](server/sql/foreign-keys.sql)을 `myeon_lab`에서 한 번 실행합니다. 엔티티가 ID 값만 저장해 JPA가 외래키를 만들지 않기 때문입니다.

4. 앱을 실행합니다. CORS 설정 때문에 5173 포트를 사용해야 합니다.

   ```bash
   cd app
   flutter pub get
   flutter run -d chrome --web-hostname localhost --web-port 5173
   ```

## 테스트

```bash
cd app && flutter test              # 위젯·모델 테스트 10개

cd server && sh gradlew bootJar     # 서버 JAR을 만든 뒤
python e2e/verify.py                # 실제 서버와 MySQL로 통합 검증 (DB_PASSWORD 필요)
```

### 통합 테스트로 확인한 결과

| 상황 | 결과 |
| --- | --- |
| 이미 있는 아이디로 가입 | 409 |
| 틀린 비밀번호로 로그인, 로그아웃 후 회원 정보 조회 | 401 |
| 로그인하지 않고 글 등록 | 401 |
| CSRF 토큰 없이 글이나 사진 등록 | 403 |
| 다른 회원의 글·사진·댓글 수정과 삭제 | 403 |
| 확장자와 실제 형식이 다르거나 손상된 사진 | 400, 기존 사진 유지 |
| 5MB를 넘는 사진 | 413, 기존 사진 유지 |
| 사진 교체, 글 삭제 | 이전 사진 파일도 함께 삭제 |
| 같은 회원이 좋아요를 두 번 요청 | 한 번만 반영 |
| 회원 20명이 동시에 좋아요 | 20건 모두 성공, 합계 20 증가 |

통합 테스트는 별도 DB `myeon_lab_e2e`에서 실제 HTTP 요청으로 실행합니다. 교착 상태를 재현하는 조건까지 확인하려면 이 DB에도 외래키를 적용해야 합니다.

## 한계와 다음 단계

- 목록을 한 번에 모두 가져옵니다. 데이터가 늘어나기 전에 페이지네이션이 필요합니다.
- 브라우저용 HTTP 어댑터를 사용해 현재는 웹에서만 동작합니다.
- API 주소가 `localhost`로 고정되어 있어 배포하려면 환경별 설정이 필요합니다.
- 통합 테스트를 직접 실행합니다. GitHub Actions 같은 CI에서 자동으로 실행할 필요가 있습니다.
