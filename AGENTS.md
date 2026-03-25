# Repository Guidelines

## Project Structure & Module Organization

本仓库是一个双工程仓库，不是根目录 Cargo workspace。后端 Rust HTTP 服务位于 `server/`，其中 `server/src/main.rs` 负责启动 `axum` 服务，`server/src/app.rs` 定义路由与响应，`server/src/system_info.rs` 提供版本和访问地址信息，`server/src/lib.rs` 统一导出模块。集成测试位于 `server/tests/`，当前包含 `server/tests/version_api.rs`。

前端 Flutter 工程位于 `client/`，入口代码在 `client/lib/main.dart`，平台目录按 Flutter 默认结构展开。正式文档放在 `docs/`，按主题继续拆分为 `docs/develop/`、`docs/project/`、`docs/research/` 等子目录；讨论和评审材料放在 `discuss/`。不要手动提交生成产物，例如 `server/target/`、`client/build/` 和 `client/.dart_tool/`。

## Build, Test, and Development Commands

- 在 `server/` 目录执行 `cargo run`：本地启动后端服务，默认监听 `0.0.0.0:3000`。
- 在 `server/` 目录执行 `cargo test`：运行后端单元和集成测试。
- 在 `server/` 目录执行 `cargo fmt --all`：按 Rust 标准格式化后端代码。
- 在 `server/` 目录执行 `cargo clippy --all-targets --all-features -D warnings`：执行静态检查并将告警视为失败。
- 在 `server/` 目录执行 `cargo check`：快速检查后端编译错误，适合改动后的即时验证。
- 在 `client/` 目录执行 `flutter pub get`：同步 Flutter 依赖。
- 在 `client/` 目录执行 `flutter run`：本地启动前端应用。
- 在 `client/` 目录执行 `flutter test`：运行 Flutter 测试。
- 在 `client/` 目录执行 `dart format .`：格式化 Dart 代码；如项目需要，可再配合 `flutter analyze` 做静态检查。

## Coding Style & Naming Conventions

后端遵循 Rust 默认风格，使用 4 空格缩进，并在提交前运行 `cargo fmt --all`。模块与函数名使用 `snake_case`，类型名使用 `PascalCase`，常量使用 `SCREAMING_SNAKE_CASE`。新增后端路由时，优先在 `server/src/app.rs` 中保持“路由注册 + 小函数处理器”的结构；复杂逻辑拆到独立模块，避免单文件持续膨胀。

前端遵循 Flutter / Dart 常规约定，优先保持 `client/analysis_options.yaml` 中的 lint 规则一致。Dart 代码使用清晰、描述性的命名；Widget 按职责拆分，避免把状态、布局和业务逻辑混在一个大组件里。

## Testing Guidelines

后端测试使用 `tokio::test`、`tower::ServiceExt` 和 `axum` 路由直连方式。新增接口时，至少补一个成功路径测试；修复缺陷时，优先增加回归测试。测试文件建议放在 `server/tests/` 下并按功能命名，例如 `server/tests/conversation_api.rs`，测试名使用 `action_expected_result` 风格，例如 `get_v_returns_name_and_version`。

前端新增或修改交互时，优先补充 `client/test/` 下的 Flutter 测试；如果是纯 UI 变更，至少确认 `flutter test` 通过。涉及平台差异的改动，应分别确认桌面端和移动端的行为没有被破坏。

## Commit & Pull Request Guidelines

当前仓库还没有提交历史，可从现在开始统一规范：提交信息使用中文、祈使句、聚焦单一目的，例如 `新增会话列表接口测试`。PR 应包含变更摘要、验证命令及结果、相关任务或问题链接；若接口返回结构变更，请附示例 JSON 或截图。

## Security & Configuration Tips

当前后端服务端口写死为 `7000`；如需改为配置项，请保持默认值稳定并同步更新测试。不要在源码或文档中提交密钥、令牌或本地环境特定地址。新增对外接口时，先检查输入校验、错误响应和空数据场景。若后续在 `client/` 中引入前后端联调约定，优先写入 `docs/`，避免只散落在实现里。
