# StudyBot v9.16 Lane A：Gradle 全量单测报告

- 基线：`origin/main = 0895d78`（v9.15 合并点），已 `git fetch` 确认
- Worktree：`app-native-v916-gradle`，分支 `v916-gradle-test`（独立 worktree，未合入 main）
- 执行时间：2026-12-11 23:43–23:47 CST（15:43–15:47 UTC）
- 执行方式：只读/只测，未改任何生产代码；未发任何 IPA/APK；未付费、未动账单；未用真实 Key

## 结论（先说）

1. **Gradle 全量单测在本沙箱内无法跑通——不是代码问题，是沙箱明确拦截 Java 进程间的 TCP 通信。** Gradle 客户端与 daemon 之间必须走 127.0.0.1 TCP，沙箱对 Java 进程的这类连接返回了明确的策略拒绝（原文见 §2.4）。三种 Gradle 运行方式（daemon / `--no-daemon` / `--info` 诊断）全部在同一位置失败，daemon 本身能正常启动并监听，但客户端永远收不到它的消息。
2. **替代验证（kotlinc harness，非 Gradle 环境结果）：199 个 JVM 用例全部通过，`OK (199 tests)`，0 失败。** 分 7 个测试类逐个复核，与源码 `@Test` 计数逐项一致（见 §3）。
3. **Gradle 环境层面的验证仍是空白**：AGP/Kotlin 插件解析、整模块编译、测试任务编排等均未实际跑到。需要一台不受该 TCP 拦截的环境（或把沙箱 `other_tcp` 权限从 Deny 改为 Ask）才能拿到真正的 `:app:testDebugUnitTest` 结果。

## 1. 基线与测试规模

| 项目 | 结果 |
|---|---|
| `git fetch origin` 后 `origin/main` | `0895d78`，与任务给定基线一致 |
| Worktree HEAD | `0895d78 v9.15 merge Lane E true3d review (v915-review)` |
| 分支 | `v916-gradle-test`（只含本报告 + `v916-gradle-test-logs/` 日志，未合入 main） |
| 测试文件 | `android/app/src/test/java/com/tifen/review/data/` 下 7 个 `.kt` |
| `@Test` 计数 | 199（grep 计数，与 JUnit 实际执行数一致） |

7 个测试类：`PhotoSolveProtocolTest`（20）、`PhotoSolveProtocolV97Test`（23）、
`PhotoSolveProtocolV99Test`（46）、`PhotoSolveProtocolV910Test`（29）、
`PhotoSolveProtocolV914Test`（27）、`PhotoSolveProtocolV915Test`（44）、
`PhotoSolveLaneAFixesTest`（10）。

## 2. Gradle 尝试经过（全部失败，原因已定位）

环境：OpenJDK 21.0.13.1（`/usr/lib/jvm/java-21-openjdk-amd64`，本机唯一 JDK）、
Android SDK `~/Android/Sdk`（platform android-34、build-tools 34.0.0，与 `compileSdk = 34` 一致）、
Gradle wrapper 要求 Gradle 8.7、AGP 8.5.2、Kotlin 2.0.21、JUnit 4.13.2。
本机 `~/.gradle` 事先无 Gradle 发行版缓存、无依赖缓存。

### 2.1 Wrapper 下载失败：沙箱代理的 TLS 拦截

`./gradlew :app:testDebugUnitTest` 第一步即失败：

```text
Downloading https://services.gradle.org/distributions/gradle-8.7-bin.zip

Exception in thread "main" javax.net.ssl.SSLException: Unsupported or unrecognized SSL message
    at java.base/sun.security.ssl.SSLSocketInputRecord.handleUnknownRecord(...)
    ...
    at org.gradle.wrapper.Install.forceFetch(SourceFile:2)
GRADLE_EXIT=1
```

原因有二：① Java 不读 `http_proxy/https_proxy` 环境变量，wrapper 直连被沙箱出口拦截；
② 本机 JVM 默认信任库是断链——`$JAVA_HOME/lib/security/cacerts` 是指向
`/etc/ssl/certs/java/cacerts` 的软链，而该文件不存在（未装 `ca-certificates-java`），
Java 侧没有任何可用的 CA。

处理：用 `curl`（走沙箱代理、走系统 CA 束）从官方地址下载了 Gradle 8.7，
`gradle-8.7-bin.zip` 134,184,980 字节、SHA-256
`544c35d6bd849ae8a5ed0bcea39ba677dc40f49df7d1835561582da2009b961d`，
解压到 `~/.gradle-dist/gradle-8.7`，`gradle --version` 验证为 Gradle 8.7。
另从系统证书中找到出口 MITM 根证书 `CN=Hatch Sandbox Egress CA, O=Hatch`
（`/etc/ssl/certs/hatch-egress-ca.pem`），导入自建信任库 `~/.gradle/proxy-cacerts`，
并以 `-Dhttps.proxyHost=hatch-egress-proxy -Dhttps.proxyPort=3128`（账号密码取自环境变量，
未写入任何文件）+ `-Djavax.net.ssl.trustStore=~/.gradle/proxy-cacerts` 方式运行后续 Gradle。
（注：首轮 wrapper 失败的原始日志文件后来被第二轮命令重定向覆盖，上面引文来自该轮的
后台回执原文；其余各轮日志均已原样保存，见 `v916-gradle-test-logs/`。）

### 2.2 Daemon 模式失败：`Could not receive a message from the daemon`

用解压后的官方 Gradle 8.7 直接运行（与 wrapper 将下载的版本一致）：

```text
Starting a Gradle Daemon (subsequent builds will be faster)

FAILURE: Build failed with an exception.
* What went wrong:
Could not receive a message from the daemon.
GRADLE_EXIT=1
```

daemon 进程本身存活过（ps 可见 pid 11489），随后自行退出。

### 2.3 `--no-daemon` 同样失败

`--no-daemon` 仍会 fork 单次 daemon 并走同样的 TCP 握手，同样报错
`Could not receive a message from the daemon`（`GRADLE_EXIT=1`，
日志 `02-gradle-no-daemon-fail.log`）。

### 2.4 `--info` 诊断：daemon 监听正常，客户端连接被沙箱拦截

`--info` 轮的客户端日志（`03-gradle-info-fail.log`）：

```text
Starting process 'Gradle build daemon'. Working directory: /root/.gradle/daemon/8.7 ...
Successfully started process 'Gradle build daemon'
An attempt to start the daemon took 4.285 secs.
Removing daemon from the registry due to communication failure. Daemon information:
  DaemonInfo{pid=12296, address=[... port:46289, addresses:[/127.0.0.1]], state=Busy, ...}
FAILURE: Build failed with an exception.
Could not receive a message from the daemon.
```

daemon 自身日志（`/root/.gradle/daemon/8.7/daemon-12296.out.log`）显示它
15:45:21 成功监听 `127.0.0.1:46289`，之后 10 秒内未收到任何客户端连接，
15:45:31 因“no longer found in the daemon registry”自行干净退出。
（另：`~/.gradle/daemon/8.7/` 下 09:12–09:19 UTC 的 7 个旧 daemon 日志属于
另一批尝试——javaHome 为 `/home/hatch/jdk-21`、默认 `-Xmx1024m`——同样是
“启动成功、未执行任何构建、因注册表丢失而退出”，与本次现象一致。）

最小复现（两个独立 JVM 进程做 127.0.0.1 TCP 收发）直接拿到了沙箱的拒绝原文：

```text
CONNECTED local=/[fd8b:4f84:7d32:99:0:0:0:2]:34158
RECEIVED: muse: Other TCP connections is turned off for this assistant.
  To allow it, ask the user to open Muse settings -> Permissions ->
  Direct network protocols and switch other_tcp from Deny to Ask.
```

服务端全程未收到连接（`06-looptest-server.log` 只有 `LISTENING`，无 `ACCEPTED`）。
对照：Python 进程间 127.0.0.1 TCP 收发正常——拦截针对 Java 进程的 TCP 连接。
**结论：Gradle daemon IPC 在本沙箱内不可行；Gradle 没有不依赖 daemon TCP 的构建模式，
因此 `:app:testDebugUnitTest` 无法在本机跑通。** 解封路径二选一：
在不受拦截的环境跑，或把沙箱 `other_tcp` 权限从 Deny 改为 Ask（需用户在 Muse 设置中操作，
本次未向用户索要）。

## 3. 替代验证：kotlinc harness（明确标注：非 Gradle 环境结果）

按任务要求改用 kotlinc harness。复用 v9.10 已建的现成工具链
`~/workspace/.v910-toolchain/`（只读使用：kotlinc 2.0.21，与项目 Kotlin 2.0.21 一致；
`junit-4.13.2.jar`、`hamcrest-core-1.3.jar`、`kotlinx-serialization-*-1.7.3.jar`），
编译产物输出到 `~/.v916-gradle-test-out`（仓外临时目录）。

编译（成功，`COMPILE_EXIT=0`，无警告输出）：

```text
kotlinc -Xplugin=$TC/kotlinc/lib/kotlinx-serialization-compiler-plugin.jar \
  -cp "$TC/kotlinx-serialization-core-jvm-1.7.3.jar:$TC/kotlinx-serialization-json-jvm-1.7.3.jar:$TC/junit-4.13.2.jar:$TC/hamcrest-core-1.3.jar" \
  -d $OUT $M/PhotoSolveProtocol.kt \
  $T/PhotoSolveProtocolTest.kt $T/PhotoSolveProtocolV97Test.kt $T/PhotoSolveProtocolV99Test.kt \
  $T/PhotoSolveProtocolV910Test.kt $T/PhotoSolveProtocolV914Test.kt \
  $T/PhotoSolveProtocolV915Test.kt $T/PhotoSolveLaneAFixesTest.kt
```

其中 `$M/$T` 为本 worktree（基线 0895d78）下的 `android/app/src/main|test/java/com/tifen/review/data/`。
测试只依赖同包主源码 `PhotoSolveProtocol.kt`（kotlinx-serialization + JUnit + `java.io/net`），
其余主源码（`Models.kt`、`Repository.kt`、`PhotoSolveService.kt`、`PdfExport.kt`）未参与编译——
harness 只验证了拍照解题协议本身及其测试，不覆盖整模块编译。

执行（`org.junit.runner.JUnitCore`，7 个类一次跑完）：

```text
JUnit version 4.13.2
.......................................................................................................................................................................................................
Time: 0.592

OK (199 tests)
```

逐类复核（与 `@Test` grep 计数逐项一致）：

| 测试类 | JUnit 结果 | @Test 计数 |
|---|---|---|
| `PhotoSolveProtocolTest` | OK (20 tests) | 20 |
| `PhotoSolveProtocolV97Test` | OK (23 tests) | 23 |
| `PhotoSolveProtocolV99Test` | OK (46 tests) | 46 |
| `PhotoSolveProtocolV910Test` | OK (29 tests) | 29 |
| `PhotoSolveProtocolV914Test` | OK (27 tests) | 27 |
| `PhotoSolveProtocolV915Test` | OK (44 tests) | 44 |
| `PhotoSolveLaneAFixesTest` | OK (10 tests) | 10 |
| **合计** | **OK (199 tests)** | **199** |

无任何失败、无跳过。v9.14 的 kotlinc harness 结果（118/118、27/27）与本次 199/199 一致，
v9.15 新增的 44 个用例（`PhotoSolveProtocolV915Test`）全部通过。

## 4. 未做 / 遗留

- **未改生产代码**：`git status` 干净，仅新增本报告与日志目录；`android/local.properties`
  （`sdk.dir=/home/hatch/Android/Sdk`，本机配置）已被 `android/.gitignore` 忽略，未入分支。
- **未合入 main、未发包**：分支 `v916-gradle-test` 待 push（见 §5）。
- **Gradle 真实结果仍缺**：需在无 TCP 拦截的环境重跑 `./gradlew :app:testDebugUnitTest`
  （届时 wrapper 仍需先解决下载问题：本机已验证用 curl 预取官方发行版 + 导入出口 CA
  + 代理参数可绕过下载关；或直接在目标环境跑，网络正常时无需这些绕法）。
- 本次另发现：本机 JVM 默认信任库断链（`cacerts` 软链目标缺失）——与本次任务无关，
  但任何 Java 进程在本机做 HTTPS 都会受影响，已在本报告 §2.1 记录。

## 5. 交付物

- 本报告：`V916-GRADLE-TEST-REPORT.md`（分支 `v916-gradle-test`）
- 原始日志：`v916-gradle-test-logs/`
  - `01-gradle-daemon-mode-fail.log`（daemon 模式失败）
  - `02-gradle-no-daemon-fail.log`（`--no-daemon` 失败）
  - `03-gradle-info-fail.log`（`--info` 诊断，含 daemon 注册地址与通信失败记录）
  - `04-harness-compile.log`（空 = 编译成功无输出）
  - `05-harness-junit-all.log`（`OK (199 tests)`）
  - `06-looptest-server.log`（最小复现服务端日志，仅 `LISTENING`，无连接到达）
- 仓外临时物（未入分支）：`~/.gradle-dist/gradle-8.7`（官方发行版解压）、
  `~/.gradle/proxy-cacerts`（仅含出口 MITM 根证书的信任库）、
  `~/.v916-gradle-test-out`（harness 编译产物）、`/tmp/looptest/`（最小复现源码）。
