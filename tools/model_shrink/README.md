# model_shrink

Tripo 같은 도구에서 뽑은 무거운 GLB(수백만 폴리곤)를 게임용(약 1.9만 폴리곤, 1 MB)으로 줄인다.
Godot 내장 LOD 생성기(meshoptimizer)를 쓰므로 Godot 말고 따로 설치할 것이 없다.

```
cd tools/model_shrink
godot --headless --path . --script res://decimate.gd -- 원본.glb 결과.glb 16000 1024
xvfb-run godot --path . --rendering-driver opengl3 --resolution 600x600 --script res://preview.gd -- 결과.glb 미리보기.png 0
```

결과를 `assets/models/<art>.glb`에 넣고 `src/table/table_3d.gd`의 `MODELS`에 등록하면 그 몬스터는 초상화 대신 3D로 나온다.
뼈대가 없는 모델이라 표정 대신 `POSES`의 몸짓(기울기·돌기·떨기)으로 버릇과 감정을 보여 준다.

## 뼈대 넣기 (rig.gd)

뼈대 없는 A자 자세 캐릭터에 엉덩이·척추·머리·양팔(위팔·아래팔·손) 뼈와 가중치를 넣는다.
목·어깨·팔꿈치·손목 위치는 `ortho` 정면·옆면 렌더에서 읽어 `RIGS`에 적는다.

```
godot --headless --path . --script res://rig.gd -- 줄인모델.glb 뼈대모델.glb goblin
```

게임에서는 `table_3d.gd`의 `BONE_POSES`로 버릇과 감정을 연기한다.
- 고블린 탁자 두드리기: 오른손으로 탁자를 내리친다.
- 쥐 시선 피하기: 고개를 돌린다.
- 비웃음: 손을 턱에 댄다.
- 화남: 주먹을 든다.
- 불안: 고개를 숙이고 손을 모은다.
- 딜러: 카드를 돌릴 때 팔을 뻗는다.
