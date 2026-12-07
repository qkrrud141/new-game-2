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
