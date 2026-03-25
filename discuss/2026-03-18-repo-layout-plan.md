# 仓库目录调整实施计划

> 适用场景：将当前根目录下的 Rust 后端服务迁移到 `server/`，并预留 `client/` 目录用于后续前端项目。
> 跟踪方式：使用复选框记录进度，确认后再进入正式实施。

## 目标

- [ ] 将现有 Rust 后端服务完整迁移到 `server/` 目录中。
- [ ] 在仓库根目录创建空的 `client/` 目录，供后续前端项目使用。
- [ ] 保持后端可继续通过标准 Cargo 命令构建和测试。

## 约束与已知信息

- [ ] 当前后端项目包名已经是 `server`，根目录存在 `Cargo.toml`、`src/`、`tests/` 与 `Cargo.lock`。
- [ ] 仓库中已有 `discuss/` 文档，应保留在根目录，不随服务迁移。
- [ ] 迁移后需要让根目录成为 Cargo workspace，避免后续增加 `client/` 时目录职责混乱。
- [ ] 本次只做目录重组，不创建前端工程内容。

## 计划步骤

### 1. 调整仓库结构

- [ ] 在根目录创建 `server/` 与 `client/`。
- [ ] 将当前后端相关文件迁移到 `server/`，包括 `Cargo.toml`、`Cargo.lock`、`src/`、`tests/`。
- [ ] 保持 `AGENTS.md`、`discuss/`、`docs/`、`.gitignore` 等仓库级文件继续留在根目录。

### 2. 补齐工作区配置

- [ ] 在根目录新增 workspace 级 `Cargo.toml`，声明成员为 `server`。
- [ ] 检查 `server/Cargo.toml` 是否仍然是独立可构建包，不引入多余配置。
- [ ] 如有必要，补充根目录说明文件或占位文件，避免空目录 `client/` 被忽略。

### 3. 验证迁移结果

- [ ] 运行 `cargo test`，确认 workspace 下的后端测试仍通过。
- [ ] 运行 `cargo fmt --check` 或 `cargo fmt`，确认 Rust 项目格式化链路正常。
- [ ] 检查 `cargo run -p server` 或在 `server/` 下运行 `cargo run` 是否仍可启动服务。

## 交付结果

- [ ] 讨论计划文件：`discuss/2026-03-18-repo-layout-plan.md`
- [ ] 根目录工作区配置：`Cargo.toml`
- [ ] 后端目录：`server/`
- [ ] 前端预留目录：`client/`

## 实施后验证

- [ ] 根目录执行 `cargo test` 通过。
- [ ] `server/` 内的源代码与测试文件完整保留。
- [ ] `client/` 目录已存在，可直接用于后续前端初始化。
