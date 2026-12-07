# 라이선스 / 출처 (Soul Stakes early_fun SFX)

## 요약
| 파일 | origin | 외부 소스 | 라이선스 | 상업 이용 |
|---|---|---|---|---|
| tell_caught.ogg | synthesized | 없음 | LicenseRef-Internal-Synth (자체 제작, 알 다이 소유) | 가능 |
| milestone_50.ogg | synthesized | 없음 | 〃 | 가능 |
| milestone_25.ogg | synthesized | 없음 | 〃 | 가능 |
| allin_hush.ogg | synthesized | 없음 | 〃 | 가능 |
| read_success.ogg | synthesized | 없음 | 〃 | 가능 |
| notebook_open.ogg | synthesized | 없음 | 〃 | 가능 |

- **6개 모두 절차적 합성(numpy/scipy)으로 직접 만든 소리**예요. 외부 녹음·샘플·라이브러리 오디오를 한 조각도 쓰지 않았어요.
- 그래서 source URL / 외부 저작자 / 외부 라이선스 URL은 해당 없음이에요(만들어 낸 라이선스는 없어요).
- **AI 생성 오디오 도구는 쓰지 않았어요.** (tool / terms_url 기록 대상 없음)
- 생성 스크립트: `_src/gen_early_fun.py` (seed 고정 → 같은 결과로 재생성 가능). 중간 WAV: `_src/wav_raw/`.
- 저작권자: 알 다이(Al Dai) / 팀 사운드 디자이너 제작. SPDX 표기는 MutantBreeder 쪽과 동일한 `LicenseRef-Internal-Synth`.
- 음높이는 게임 음악(D 마이너: D·A·B♭·F)에 맞췄지만, 음악 파일을 복사·샘플링하지 않았어요.
- 기존 게임 파일(`/workspace/soulstakes_design/...`, 기존 wav·ogg)은 읽기만 했고 수정하지 않았어요.

## 파일별 기록 (programmer가 manifest에 옮길 때 그대로 사용)
```json
[
 {"id":"tell_caught","file":"tell_caught.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::tell_caught","source_url":null,"license_url":null,"tool":null,"terms_url":null},
 {"id":"milestone_50","file":"milestone_50.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::milestone_50","source_url":null,"license_url":null,"tool":null,"terms_url":null},
 {"id":"milestone_25","file":"milestone_25.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::milestone_25","source_url":null,"license_url":null,"tool":null,"terms_url":null},
 {"id":"allin_hush","file":"allin_hush.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::allin_hush","source_url":null,"license_url":null,"tool":null,"terms_url":null},
 {"id":"read_success","file":"read_success.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::read_success","source_url":null,"license_url":null,"tool":null,"terms_url":null},
 {"id":"notebook_open","file":"notebook_open.ogg","origin":"synthesized","spdx":"LicenseRef-Internal-Synth","author":"알 다이 (Al Dai) — 자체 제작","commercial_use":true,"script":"_src/gen_early_fun.py::notebook_open","source_url":null,"license_url":null,"tool":null,"terms_url":null}
]
```

## 메모
- 이 "자체 제작" 표기는 합성 스크립트를 우리가 직접 썼다는 사실에 근거해요. 법적 검토를 받은 것은 아니에요.
