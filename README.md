> 声明
> 
> 【非官方粉丝衍生作品】
> 
> 本模组为粉丝制作的非官方衍生作品，与 WHO YOU / Alliance Arts Inc. 无任何关联，
> 未获得官方认可，亦不代表任何官方内容。本模组需要正版《PUKEY GODDESS SHOT TRICK》
> 方可运行。游戏中的饮酒内容均为虚构，请勿在现实中模仿！未满 法定饮酒年龄者禁止饮酒。
> 
> Disclaimer
> 
> [Unofficial Fan-made Derivative Work]
> 
> This mod is an unofficial fan-made derivative work and is not affiliated with or
> endorsed by WHO YOU / Alliance Arts Inc., nor does it represent any official content.
> It requires a legitimate copy of PUKEY GODDESS SHOT TRICK. All drinking in the game
> is fictional. Do not imitate it in real life. No drinking under your
> local legal drinking age.

---

# ChallengeBadEndBlocklist

[English](#english)

让《酒鬼女神的酒诡》的 **地狱的 99 场对决 (aka. 挑战模式)** 下不再进入 BE! 即便是在剩余生命次数为0时，仍然继续在卫生间呕吐后再战本轮。
**注意：剧情模式的结局不受影响。**

## ❗ Spoilers Warning | 剧透警告 
本 README 会提及部分隐藏结局名称，涉及剧透！如果你还尚未解锁全部隐藏结局 / 尚未解锁挑战模式，建议谨慎阅览以下内容。

---

## 效果

| 99 模式中的情况 | 原版 | 安装后 | 实机验证 |
|---|---|---|---|
| 剩余生命为 0 时输掉对局 | 永劫沉沦 BE，只能回到标题界面重开 | 回到卫生间，同一轮重试 | ✔ |
| 以自己超量输掉对局 | 可能触发 甜心已死 | 同一轮重试 | ✔+❌，目前尚未触发\* |
| 因使用冰锥等酒量上限归零 | 自我亵渎 | 酒量上限锁死在 1 | ✔ |
| 潘多拉魔盒、为你沉醉、极寒冰狱、心生地狱 | 原版 地狱99轮 挑战模式不会触发 | 尽力拦截结局记录 | **❌** |

_\*: 原版本来就是概率问题，我没触发过，但是我的确目前没单独测试证明无法触发。_

显然，`为地狱干杯`、`女神重临`、`失乐园`、`重见繁星` 不在屏蔽范围内。

*\*\*:除了第一个之外，其他的在 99轮挑战模式 下也不可能触发的吧……*

## 安装

需要游戏版本 1.0.0 / 1.0.2 与游戏自带的 RE-UE4SS v4.0.0。`<ue4ss>` 指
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

## 已知“问题”

- 剧情模式的回归测试没有做过。所有守卫都以 `IsInChallengeMode()` 为前提。
- 平局时，是否会消耗剩余生命没有单独测试变量值。不过，从表观来看，的确正常触发了重赛。
- 模组不直接读写存档文件；游戏照常自动保存当前进度（包括蜡烛数）。
- 游戏更新可能让模组失效。日志在 `<ue4ss>\PukeyFramework.log`。

## English

Keeps the **99 Showdowns in Hell** mode of PUKEY GODDESS SHOT TRICK / Drunken Goddess Reflux out of its bad ends: losing
with no lives left wakes you in the restroom to retry the same round, just like losing a candle normally.
**Story-mode endings are untouched.** 

## ❗ Spoilers Alert
The content below is going to mention some hidden endings, so spoilers!
If you haven't unlocked all of the endings, or haven't reached 99 Showdowns in Hell mode, exercise caution when reading the content below.
**You have been warned about spoilers.**

---


| In 99 Showdowns in Hell mode | Vanilla | With the mod | Tested in game |
|---|---|---|---|
| Bust with 0 candles | _PERDITION_ Ending, have to return to title screen to start a new round | Retry same round | Yes |
| Overkill bust | May trigger _DARLING DIED_ | Retry the same round | \*Yes and No.|
| Your max intoxication reaches 0 | _SELF-POLLUTION_ | Limit stays at 1 no matter what | Yes |
| _PANDORA'S BOX_, _LUSSURIA_, _COCYTUS_, _BEHOLD, HELL IS WITHIN YOU_ | Cannot fire in Vanilla 99 Showdowns mode | \*\*Best-effort block of the ending record | **No** |

 _\*: I haven't triggered it yet during my testing rounds, but it's a question of probability in the Vanilla game also. Might be problems with it._
 
 _\**: Yes, I do know in Vanilla game those won't be fired, but there IS code for blocking those just in case some other mods caused it. You know, the typical stuff agents do when coding with your ideas._

**Install** (game 1.0.0, 1.0.2, with RE-UE4SS v4.0.0): back up your saves; copy `shared/` and
`PukeyModFramework/` from [PukeyModKit](https://github.com/ckccbaize/PukeyModKit) into `ue4ss\Mods\`;
add `shared/UEHelpers/` from the RE-UE4SS v4.0.0 release if missing; clone this repo to
`ue4ss\Mods\ChallengeBadEndBlocklist\`; put `PukeyModFramework : 1` in `ue4ss\Mods\mods.txt`.

**Config**: `Scripts/config/config.lua`. The optional `neutralFamOnLoss` (default `false`) replaces
Femme's post-loss reaction, including the eerie expression, with her normal idle.

**Limits**: 
- Story mode was not regression-tested.
- Whether Draw causes life lost is not explicitly tested with code accessing variables, but from my experience, it works as usual like vanilla, resulting in a rematch with her.
- the mod does not access save files directly, though the game autosaves your run as usual.

## License

MIT, see [LICENSE](LICENSE). Game names and assets belong to their owners; this repository
contains no game assets.
