【非官方粉丝衍生作品】
本模组为粉丝制作的非官方衍生作品，与 WHO YOU / Alliance Arts Inc. 无任何关联，
未获得官方认可，亦不代表任何官方内容。本模组需要正版《PUKEY GODDESS SHOT TRICK》
方可运行。游戏中的饮酒内容均为虚构，请勿在现实中模仿；未满 20 岁或法定饮酒年龄者禁止饮酒。

[Unofficial Fan-made Derivative Work]
This mod is an unofficial fan-made derivative work and is not affiliated with or
endorsed by WHO YOU / Alliance Arts Inc., nor does it represent any official content.
It requires a legitimate copy of PUKEY GODDESS SHOT TRICK. All drinking in the game
is fictional. Do not imitate it in real life. No drinking under 20 or under your
local legal drinking age.

# ChallengeBadEndBlocklist

[English](#english)

让《酒鬼女神的酒诡》（PUKEY GODDESS SHOT TRICK，Steam 4150720）的 **99 Showdowns in Hell**
模式不再进入 BAD END：没有蜡烛时输掉对局，也像还有蜡烛一样在洗手间醒来、重打同一轮。
**剧情模式的结局不受影响。**

> 本 README 会提及结局名称（剧透）。

## 效果

| 99 模式中的情况 | 原版 | 安装后 | 实机验证 |
|---|---|---|---|
| 0 蜡烛时醉倒 | PERDITION，回到第 1 轮 | 同一轮重试 | 是 |
| 严重过量（overkill） | 可能触发 DARLING DIED | 同一轮重试 | 是 |
| 酒量上限归零 | SELF-POLLUTION | 上限保持为 1 | 是 |
| PANDORA'S BOX、LUSSURIA、COCYTUS、BEHOLD | 原版 99 模式不会触发 | 尽力拦截结局记录 | **否** |

`A TOAST TO HELL`、`GODDESS REGAINED`、`PARADISE LOST`、`RIVEDER LE STELLE` 不在屏蔽范围内。

## 安装

需要游戏版本 1.0.0 与游戏自带的 RE-UE4SS v4.0.0。`<ue4ss>` 指
`PUKEY_GODDESS_SHOT_TRICK\PUKEY_GODDESS_SHOT_TRICK\Binaries\Win64\ue4ss`。

1. **先备份存档**：`%USERPROFILE%\AppData\LocalLow\AllianceArts\PUKEY_GODDESS_SHOT_TRICK\*.sav`。
2. 从 [PukeyModKit](https://github.com/ckccbaize/PukeyModKit) 复制 `ue4ss/Mods/shared/` 和
   `ue4ss/Mods/PukeyModFramework/` 到 `<ue4ss>\Mods\`。
3. 如果 `<ue4ss>\Mods\shared\UEHelpers\` 不存在，从
   [RE-UE4SS v4.0.0](https://github.com/UE4SS-RE/RE-UE4SS/releases/tag/v4.0.0) 的压缩包里复制过去。
4. 把本仓库放到 `<ue4ss>\Mods\ChallengeBadEndBlocklist\`。
5. 在 `<ue4ss>\Mods\mods.txt` 中写入：

   ```text
   PukeyModFramework : 1
   ```

   本模组靠自带的 `enabled.txt` 启用。

卸载：删除 `ChallengeBadEndBlocklist` 目录。

## 配置

`Scripts/config/config.lua`

| 选项 | 默认 | 说明 |
|---|---|---|
| `enabled` | `true` | 总开关 |
| `dryRun` | `false` | 只记录日志，不拦截 |
| `blockBadEnds` | 全部 7 个 | 结局记录拦截清单；不会关闭上面的蜡烛、过量和上限守卫 |
| `candleLossRetrySameRound` | `true` | 0 蜡烛失败时补一支蜡烛 |
| `selfPollutionMinMax` | `1` | 99 模式中酒量上限的最小值 |
| `neutralFamOnLoss` | `false` | 扩展功能：失败后 Femme 不做反应动作（包括那个诡异表情），改为普通待机 |
| `debugLog` / `debugHotkeys` | `false` | 调试日志；热键 F4–F7、F9 |

## 已知限制

- 剧情模式的回归测试没有做过。所有守卫都以 `IsInChallengeMode()` 为前提。
- 双方同时醉倒（平局）时，补给的蜡烛是否会被消耗未经验证。
- 模组不直接读写存档文件；游戏照常自动保存当前进度（包括蜡烛数）。
- 游戏更新可能让模组失效。日志在 `<ue4ss>\PukeyFramework.log`。

## English

Keeps the **99 Showdowns in Hell** mode of PUKEY GODDESS SHOT TRICK out of its bad ends: losing
with no candles left wakes you in the restroom to retry the same round, just like losing a candle.
**Story-mode endings are untouched.** (Ending names below are spoilers.)

| In 99 mode | Vanilla | With the mod | Tested in game |
|---|---|---|---|
| Bust with 0 candles | PERDITION, back to round 1 | retry same round | yes |
| Overkill bust | may trigger DARLING DIED | retry same round | yes |
| Alcohol limit reaches 0 | SELF-POLLUTION | limit stays at 1 | yes |
| PANDORA'S BOX, LUSSURIA, COCYTUS, BEHOLD | cannot fire in vanilla 99 mode | best-effort block of the ending record | **no** |

**Install** (game 1.0.0, bundled RE-UE4SS v4.0.0): back up your saves; copy `shared/` and
`PukeyModFramework/` from [PukeyModKit](https://github.com/ckccbaize/PukeyModKit) into `ue4ss\Mods\`;
add `shared/UEHelpers/` from the RE-UE4SS v4.0.0 release if missing; clone this repo to
`ue4ss\Mods\ChallengeBadEndBlocklist\`; put `PukeyModFramework : 1` in `ue4ss\Mods\mods.txt`.

**Config**: `Scripts/config/config.lua`. The optional `neutralFamOnLoss` (default `false`) replaces
Femme's post-loss reaction, including the eerie expression, with her normal idle.

**Limits**: Story mode was not regression-tested; a double bust (draw) is unverified; the mod does
not access save files directly, though the game autosaves your run as usual.

## License

MIT, see [LICENSE](LICENSE). Game names and assets belong to their owners; this repository
contains no game assets.
