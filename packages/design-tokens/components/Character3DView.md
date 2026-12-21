# Character3DView

원본 3D 뷰어(WebGL)의 메시·셰이더·물리를 **네이티브로 이식**해 털이 있는 캐릭터를 그리고, 귀·담요·베개 터치에 반응하는 공용 컴포넌트. iOS는 Metal, Android는 OpenGL ES 3.0을 쓴다.

## 인터페이스

- **iOS**: `CoupleCharacter3DView(assetKey: String, onReady: () -> Void)`
- **Android**: `CoupleCharacter3DView(assetKey: String, modifier: Modifier = Modifier, onReady: () -> Unit = {})`
- **호출처** (`CharacterAvatarView` / `CharacterAvatar`, `isPrimary == true`)
  - `avatar.png`를 먼저 보여주고, 첫 3D 프레임이 그려져 `onReady`가 호출되면 0.25초 동안 크로스페이드한다.
  - 다운로드·해석·GPU 준비가 실패하면 `onReady`가 호출되지 않아 PNG가 그대로 남는다.
  - PNG를 아직 받지 못한 동안에는 대체 아이콘 없이 자리만 비워 둔다.

## 모델 파일 (`model-v1.bin`)

| `assetKey`          | R2 경로                         |
| ------------------- | ------------------------------- |
| `character_me`      | `characters/bunny/model-v1.bin` |
| `character_partner` | `characters/cat/model-v1.bin`   |

앱은 받은 파일을 기기에 계속 보관한다. 모델을 바꿀 때는 덮어쓰지 말고 새 이름(`model-v2.bin`)으로 올린 뒤 `CoupleRemoteAssets`의 경로를 바꾼다.

```bash
node tools/scripts/pack-character-model.mjs viewer.html bunny model-v2.bin
```

- 메시·담요 모양은 이 파일만 바꾸면 두 앱에 함께 반영된다.
- 색·털 질감(셰이더)과 움직임(물리)은 앱 코드에 있어 원본이 바뀌면 iOS·Android 코드를 함께 고친다.

## 구조

두 플랫폼이 같은 이름과 역할로 나뉜다.

| 파일                     | 역할                                    |
| ------------------------ | --------------------------------------- |
| `Character3DModel`       | 모델 파일 해석, 털 생성                 |
| `Character3DCloth`       | 담요 천 시뮬레이션과 몸·바닥 충돌       |
| `Character3DBlanketMesh` | 시뮬레이션 격자를 두께 있는 메시로 변환 |
| `Character3DScene`       | 스프링·시선 상태, 터치한 부위 판정      |
| `Character3DShaders`     | 원본 GLSL (iOS는 같은 식의 Metal)       |
| `Character3DRenderer`    | 그림자 → 몸·담요 → 털 순서로 그리기     |

담요와 털 테스트의 기대값은 원본 JS를 같은 입력으로 돌려 얻은 값이며 두 플랫폼이 공유한다.

## 인터랙션

| 터치                   | 반응                                          |
| ---------------------- | --------------------------------------------- |
| 귀 탭 / 드래그         | 쫑긋 흔들림 / 당긴 만큼 휘었다가 복원         |
| 담요 드래그            | 천이 끌려 올라왔다가 놓으면 가라앉음          |
| 베개 누르기            | 누른 자리가 움푹 들어갔다가 복원              |
| 코 탭                  | 눈이 몰리고 두 귀가 쫑긋                      |
| 별 탭 / 고양이 꼬리 탭 | 두 귀(고양이는 꼬리도) 쫑긋 / 꼬리 흔들기     |
| 그 외 드래그           | 눈동자만 따라감. 원본의 회전 기능은 쓰지 않음 |

터치 중에는 눈동자가 손가락을 따라간다. 움직임이 모두 멈추면 렌더링도 멈춘다.
