# Test templates

이 폴더는 Unity Test Framework용 EditMode / PlayMode 샘플입니다. 키트를 프로젝트 루트에 복사하면 `Assets/Tests/`로 들어갑니다.

- 에디터를 한 번 열면 `.meta`가 자동 생성됩니다.
- 게임 코드를 테스트하려면 해당 게임 `.asmdef` 이름을 `Game.EditMode.Tests.asmdef` / `Game.PlayMode.Tests.asmdef`의 `references`에 추가하세요.
- 샘플 테스트는 엔진 API만 사용하므로 게임 코드에 의존하지 않습니다.
- 새 기능은 여기에 테스트를 추가한 뒤 `engines/unity/scripts/run-tests.sh`로 확인하세요.
