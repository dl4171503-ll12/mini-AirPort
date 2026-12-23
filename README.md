<p align="center"><img src="docs/icon.png" width="112" alt="迷你机场"></p>

# 迷你机场 · Mini Airport

**嫌登机口太远？那你来设计吧！**<br>
*Gate too far away? Design your own airport!*

从一条短跑道和一座红瓦小楼开始，你会把第二座航站楼放在哪里？沿着原楼加长指廊，还是把两座楼的入口相对布置，让它们共用一条接驳路？

**[在浏览器里玩](https://dl4171503-ll12.github.io/mini-AirPort/)**　·　[下载 Windows 和 macOS 直装包](https://github.com/dl4171503-ll12/mini-AirPort/releases/latest)

从 v0.5.13 开始，游戏启动时会在后台检查本仓库发布的签名版本清单。主菜单右上角的圆箭头可以手动重试。兼容的地图、场址和海岸数据会下载到本机，游戏进行中收到的数据在下次启动应用。Windows 和 macOS 会暂存兼容的游戏内容包，重启生效。移动端、网页或无法自动替换的版本会提示更新。iOS 用户需要安装重新签名的新版 IPA。断网仍能使用本机版本，个人存档不会上传或被同步包覆盖。v0.5.12 及更早版本需先手动升级一次。

![五星航站楼的机位布置](docs/dense.png)

首次加载需要下载约 12 MB 资源。网络慢时可[下载与网页版同步的离线包](https://dl4171503-ll12.github.io/mini-AirPort/MiniAirport-Offline.zip)，解压后用 Edge 或 Chrome 打开 MiniAirport-Offline.html。也可在在线加载页点「载入离线网页」，选择同版本 HTML 文件。网页版和下方 v0.5.15 桌面版均从空地开局。「新建游戏」固定在首位，进入空地就会创建独立存档。「继续存档」恢复上次进度，旧机场可从「存档」打开。

## 廊桥优先和拥堵判定

进港和返航时优先选能接纳该机型、滑行道连通的空廊桥。驻场飞机也会先尝试从原机位滑到廊桥上客。只有找不到合适廊桥时，才使用露天位接驳。返航飞机在廊桥下客后仍可以回露天位停放。

正常和极限模式只在**同一条队列同时堵住 6 架或更多飞机**时关闭机场。滑行时被前机连续挡住 5 个游戏秒才计入，恢复移动即清零。橙红色圆圈标出被堵飞机。两个地点各堵 3 架不会合并，历史拥堵次数也不累计。等待起降、等空位和上下客本身不计数。开放与创意模式不会因此结束。

[查看全部图标及用法](#图标速查)

## 运营奖励

每日 10 分起，每 5 分弹出一次补给。获得 1 座廊桥及 12 格滑行道，正常模式滑行道始终不限量。每 25 分额外送 1 个露天位。单日 100 分再送 1 个指廊，并可选延长跑道或新增跑道。遇到下列累计里程碑时改用五组奖励。

累计 300、500、1000、3000、6000、10000、15000、50000、100000 分时，游戏暂停发放补给。先确认第一组，再逐页选择一个组合。未选完的页面随存档保留。

| 300 分 | 左侧组合 | 右侧组合 |
| --- | --- | --- |
| 基础补给 | 50 露天位、100 登机廊桥、100 指廊、1000 格滑行道 | 全部领取 |
| 跑道 | 延长 1 次、新建 2 条 | 延长 3 次、新建 1 条 |
| 航站楼 | 新建 1 座、升级 1 次 | 升级 3 次 |
| 机库或连廊 | 2 座机库 | 1 份连廊 |
| 配套设施 | 1 座机库、5 份连廊 | 2 座机库、5 个露天位 |

每往后一个里程碑，第一组多 10 个露天位和 20 个指廊，含机库的组合各多 1 座机库，第五组右侧多 5 个露天位。1 份连廊可建 5 格滑行道的长度，剩余长度可继续用。

### 怎样花额度

- 选跑道，再点双向箭头。点跑道选中，点外侧虚线上的目标位置，或从端点沿跑道轴线向外拖。每次额度两端各可增加原长的四分之一，回拖不计。拖过一个额度的长度可连续使用多次。剩余端长绑定原跑道，未用的次数可以留给其他跑道。
- 300 分起拿到新楼额度就能选全部模板。道路、滑行道、机位和廊桥不阻挡楼体。相贴会自动连廊，楼体和跑道不能重叠。星形按钮用于升级旧楼，第一次翻新，后续扩建。
- 点保存右边的圆箭头进入位置编辑。拖动楼体移动，拖蓝色旋转柄调整朝向，拖金色端点改变指廊方向和长度。点右上角勾确认，点左上角返回撤销本次调整。编辑不消耗升级机会。
- 选中工具时显示蓝圈。点跑道后可拖线，也可以点两次确定起终点。运营模式拖过最大长度时会自动停在上限。触控放置建筑时，支持点选后点地图或长按拖放。
- 设置里的模式滑块关闭时使用设备默认操作。触屏设备默认用手指拖放，电脑默认用键鼠点选。打开滑块切到另一套操作，再关闭即可恢复默认。手指和鼠标图标显示对应方案，设置在本设备保留。
- 键鼠模式下点开航站楼或登机廊桥面板，点选款式，移动鼠标查看阴影，单击落位。廊桥可选自动、短、长。停机坪点选后单击地图放置，跑道从一端拖到另一端。
- 触控模式下点开工具面板，在具体形状上按住约半秒。蓝圈走完后保持按住，拖到地图上，松手放置。拖回按钮或加第二根手指取消。停机坪和机库可直接从工具栏拖出。
- 画连廊时先滑过第一座楼，再拖到另一座楼松手。长按跑道或滑行道按钮半秒，拖到起点停约四分之一秒，看到蓝点后继续拉到终点松手。没有拉线就不会建造。也可以点选工具，直接在地图上从起点拖到终点。
- 正常和无限模式可以用橡皮拆跑道，拆完最后一条仍可免费重建一条。点保存旁边的圆箭头后拖动跑道调整位置，拖旋转柄调整角度。
- 原生 macOS、iOS 和 iPadOS 26 起自动启用液态玻璃风格图标。较早的 iPhone 和 iPad 系统保留经典按钮，其他版本默认使用半透明磨砂按钮。
- 电脑上选中对象后，Ctrl + 方向键旋转 5°，Ctrl + Shift + 方向键沿屏幕方向微调位置。位置编辑允许建筑相互穿过，请在确认前检查布局。默认道路会尽量绕开跑道，长按道路可手动调整。
- 点滑行道选中整笔，拖线移动，拖蓝色圆箭头绕中心旋转。点勾后重新计算滑行路线，点返回可撤销。旧存档如果缺少笔画记录，只能按段调整。
- 用指廊围出卫星厅，拖回起点闭合。两边之间可以再拉指廊或连廊，中间交叉处自动连通。
- 同一工具也可以移动跑道、整笔滑行道、露天位、机库、廊桥和车站。指廊根部会吸附到所属航站楼，码头需沿海岸放置。移动后请检查滑行路线是否仍连通。
- 正常和无限模式可用橡皮单独拆指廊，也可以拆航站楼。拆楼会同时拆除附属指廊和廊桥，返还相应建设额度。极限模式保留禁拆规则。
- 四角星只用于升级。创意模式下，点保存右侧的圆箭头，选中航站楼后拖动底部滑块调整大小。普通楼伸出的指廊沿用所在楼的橙红屋顶，翻新时随该楼变成银白色。
- 除极限模式外，橡皮在露天位内优先删除机位，保留滑行道。正在使用的机位先停止分配，等飞机离开后再拆。
- 存档列表每行右侧有垃圾桶。再次确认会删除这局在当前设备或浏览器中的存档和历史，其他机场、已导出文件与私有备份保留。

![只翻新左侧航站楼，右侧指廊保留红瓦](docs/two_roofs.png)

## 驻场飞机怎么运营

每个露天位可停一架飞机，每座机库可容纳三架。露天位上的飞机在没有合适廊桥时可以通过接驳车上客，机库里的飞机先滑到可用廊桥或露天位。请把这些设施接入滑行道，并保留一条通往跑道的路线。

驻场飞机卸客后至少整备 8 个游戏秒。有出发旅客且路线畅通时，飞机会接客、起飞，在外飞行约 60 个游戏秒后申请返航。跑道或机位忙时会等待。返航后会回到原露天位或机库。存档会记录每架驻场飞机的状态，跨天不会扣掉飞机。

## 移动、布线和存档

- 点保存右侧的圆箭头，直接拖动航站楼。点对勾确认，点取消还原。移动后检查机坪和原有滑行道的衔接。
- 点击滑行道工具，选择波浪线或直线。波浪线沿拖动轨迹绘制，直线只连接起点和终点。每个机场会记住自己的选择。端点按光标落点绘制，贴到既有滑行道时自动接通。
- 点击左上角设置旁边的软盘保存。看到蓝圈对勾后即可刷新。如果出现红色感叹号，请保持页面打开并从设置导出备份。编辑航站楼或轨道时，先点对勾确认再保存。
- 地下地铁和铁路可以穿过跑道、指廊与航站楼，也能直接在下方设站。地面和高架仍需避让。
- 暂停施工也会保存。进入存档页，点右上角历史按钮，选择旧版本即可另存恢复。网页每个存档最多保留最近 16 版。清除站点数据、换设备或换浏览器前，请在设置中导出存档，参考[备份和恢复](database/README.md)。游戏不会自动向 GitHub 发送玩家数据。

## 下载与选版

**建议优先下载桌面版游玩。** 鼠标和大屏幕更方便精确放置廊桥、调整指廊和规划滑行路线。五个直装包均可在 [GitHub Releases](https://github.com/dl4171503-ll12/mini-AirPort/releases/latest) 下载。只需选择与你的电脑匹配的一个。

| 系统 | 处理器 | 压缩包 |
| --- | --- | --- |
| Windows | x64，常见 Intel 和 AMD 64 位电脑 | [MiniAirport-Windows-x64.zip](https://github.com/dl4171503-ll12/mini-AirPort/releases/download/v0.5.15/MiniAirport-Windows-x64.zip) |
| Windows | ARM64，例如 Snapdragon X | [MiniAirport-Windows-ARM64.zip](https://github.com/dl4171503-ll12/mini-AirPort/releases/download/v0.5.15/MiniAirport-Windows-ARM64.zip) |
| Windows | x86，32 位 | [MiniAirport-Windows-x86.zip](https://github.com/dl4171503-ll12/mini-AirPort/releases/download/v0.5.15/MiniAirport-Windows-x86.zip) |
| macOS | Apple 芯片，M 系列 | [MiniAirport-macOS-Apple-Silicon.zip](https://github.com/dl4171503-ll12/mini-AirPort/releases/download/v0.5.15/MiniAirport-macOS-Apple-Silicon.zip) |
| macOS | Intel 64 位 | [MiniAirport-macOS-Intel.zip](https://github.com/dl4171503-ll12/mini-AirPort/releases/download/v0.5.15/MiniAirport-macOS-Intel.zip) |

Windows 可在「设置 → 系统 → 系统信息」中查看系统类型。Mac 可在苹果菜单中选择「关于本机」，查看芯片或处理器。

## iPhone 与 iPad

1. 用 Safari 打开 [迷你机场网页版](https://dl4171503-ll12.github.io/mini-AirPort/)。
2. 点「共享」，向下滑动后点「添加到主屏幕」。部分 Safari 布局需先打开页面菜单。
3. 如果看到「作为网页 App 打开」，建议开启。点「添加」，之后直接从主屏幕的飞机图标启动，横屏体验更好。

首次启动需联网下载游戏资源。添加到主屏幕不保证离线可玩。找不到入口时可参考 [Apple 使用指南](https://support.apple.com/zh-cn/guide/iphone/iphea86e5236/ios)。

## 第一班飞机

1. 点「新建游戏」，选上海、深圳或东京，再选一个场址。骰子图标可以随机挑选。
2. 选模式并点三角形。第一次试建推荐最右侧的紫色魔杖，即创意模式。
3. 新局从空地开始。选跑道工具，拖出一条短跑道。点带加号的小楼，在跑道下方留出一段距离再点空地。深底白图标表示有额度，白底深色图标表示暂不可用。
4. 用滑行道把跑道连到航站楼前的灰色机坪，在楼边点加号安装廊桥。露天位可自由选址，需亲手把滑行道拖到机位内。右上角三角形开始运营，缺设施时会提示相应工具。
5. 飞机图标下显示本局累计起降分，起飞和降落各计一分。左上角返回键可以继续、返回地图选址或回到主菜单。网页存档保存在当前浏览器里，清除站点数据会一并删除。

想先练习时，点主菜单左下角的手形图标，跟着动画拖动或点击。教学独立运行，不写入存档。

| 模式 | 玩法 |
| --- | --- |
| 普通 | 开局可建一条短跑道、一座小航站楼。滑行道不限量，多条路径接通时飞机会优先避开拥堵 |
| 极限 | 已建成的设施不能拆除，航班到达间隔更不规律 |
| 开放 | 航班间隔长，堵塞不会关场 |
| 创意 | 开放模板和建设工具，可自由拆建 |


## 多跑道和露天位

- 跑道数量没有固定上限。创意模式直接拖出下一条。运营模式单日达到 100 分后，点跑道工具，选择平行线图标，再拖出新跑道。每条跑道都要自己接通滑行道。
- 露天位没有六个的上限。选择三格机位图标，点空地放置，再把滑行道拖到机位。只建露天位也能运营，仍需一座航站楼。机位旁的滑行道提示表示尚未接入附近的滑行道。

## 在对面建第二座楼

![两座朝向相反的航站楼和各自的指廊](docs/paired.png)

在创意模式打开航站楼工具，点模板栏右侧的双三角按钮。选原楼中心，缩小视野，再点对面空地。新楼沿用原楼的模板、大小与附属指廊，整体旋转 180°。接近原楼中轴时会自动对齐。廊桥、跑道和轨道需另行安排。请给水域、其他楼体和跑道留出空间。

- **指廊**　从楼边或已建指廊任意一段按住拖出。空地单击会新建卫星厅。点卫星厅中部可切换接驳车和小单轨，拖动主楼到卫星厅可直接接通。
- **登机廊桥**　创意模式的老式小楼有五个推荐位置。还可在楼边自由放置，蓝色可建，红色表示冲突。
- **调整形状**　点保存旁的圆箭头打开编辑，拖金点调整五星楼的单条指廊，蓝环旋转整座楼，创意模式下可拖滑块调整尺寸。更换模板或重建会影响已有机位及相关飞机，建议先暂停。
- **轨道交通**　先放车站，再把两侧轨道端点拖到同类同层的车站。地下可直接在航站楼下设站。

## 操作

| 设备 | 移动与缩放 | 建造 |
| --- | --- | --- |
| 鼠标 | 空手左键拖动平移，选中工具时用中键或 Shift + 左键拖动，滚轮缩放 | 左键点选或拖建，右键取消 |
| 触控板 | 双指捏合缩放，支持平移手势，具体取决于驱动和浏览器 | 点击或按住拖动 |
| 手机、iPad | 双指转动旋转视角，捏合缩放，同向拖动平移，未选工具时单指滑动也可平移 | 长按形状半秒后拖放，建议横屏，竖屏浏览器自动横向展示 |

WASD 沿屏幕方向平移。← 或 ↑ 逆时针旋转，→ 或 ↓ 顺时针旋转。数字 0 复位视角。空格暂停或继续，F 调速，Ctrl+Z 撤销滑行道。建议用支持 WebGL 2 的浏览器。触控板不发送捏合事件时可以用滚轮。浏览器全屏及音频功能受设备限制。

## 大型机场与地图边界

建筑、滑行道、飞机较多或持续掉帧时，游戏会自动进入节省资源模式。跑道、航站楼和滑行道会缓存，改建时更新。远景会减少装饰和飞机细节，旅客、航班和计分仍继续模拟。

15 个场址的地图各向外扩展，场地范围从 8.64 × 5.40 公里扩大到 11.52 × 7.20 公里。原存档使用原来的建筑坐标。缩小到刚好铺满屏幕时会停止，旋转画布或调整窗口后会重新计算缩放下限。

## 桌面版

Windows 解压后运行 MiniAirport.exe。macOS 通用包解压后将「迷你机场.app」拖入「应用程序」。两个平台的发布包均未使用商业开发者证书签名，macOS 包使用本地临时签名，未做 Apple 公证。只在确认来源后运行，遇到安全提示也可以直接使用网页版。

## 图标速查

相同图标在不同页面复用。下列图标由游戏渲染导出，手柄和状态标记在图鉴中单独展示。

### 常用操作

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/play.png" width="42" alt="开始或继续"> | 开始或继续 | 在选图和模式页确认，运营时恢复时间 |
| <img src="docs/icons/pause.png" width="42" alt="暂停"> | 暂停 | 暂停航班后继续施工 |
| <img src="docs/icons/fast.png" width="42" alt="加速"> | 加速 | 在 1、2、4、12 倍速间切换 |
| <img src="docs/icons/back.png" width="42" alt="返回"> | 返回 | 查看规则、继续、返回地图或主菜单 |
| <img src="docs/icons/reset.png" width="42" alt="历史或重开"> | 历史或重开 | 存档页切换历史，失败后重新开局 |
| <img src="docs/icons/settings.png" width="42" alt="设置"> | 设置 | 调整声音、语言和显示 |
| <img src="docs/icons/disk_save.png" width="42" alt="保存"> | 保存 | 保存当前进度，等蓝圈对勾出现再刷新 |
| <img src="docs/icons/failed_save.png" width="42" alt="保存失败"> | 保存失败 | 保留页面，去设置导出备份 |
| <img src="docs/icons/confirm.png" width="42" alt="确认"> | 确认 | 领取补给或提交当前编辑 |
| <img src="docs/icons/trash.png" width="42" alt="删除存档"> | 删除存档 | 存档列表中选择一局，二次确认后删除该局及本机历史 |
| <img src="docs/icons/lesson.png" width="42" alt="教学"> | 教学 | 跟随手势练习，不写入存档 |
| <img src="docs/icons/exit.png" width="42" alt="退出"> | 退出 | 关闭桌面游戏 |
| <img src="docs/icons/wide.png" width="42" alt="全屏"> | 全屏 | 切换窗口或全屏 |
| <img src="docs/icons/audio.png" width="42" alt="声音"> | 声音 | 打开音效 |
| <img src="docs/icons/mute.png" width="42" alt="静音"> | 静音 | 关闭音效 |
| <img src="docs/icons/dice.png" width="42" alt="随机"> | 随机 | 地图顶部随机城市，底部随机场址 |

### 模式与计分

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/normal.png" width="42" alt="正常"> | 正常 | 从基础额度开始，滑行道不限量 |
| <img src="docs/icons/extreme.png" width="42" alt="极限"> | 极限 | 不能拆除设施，注意滑行通路 |
| <img src="docs/icons/open.png" width="42" alt="开放"> | 开放 | 节奏较慢，拥堵不会关场 |
| <img src="docs/icons/creative.png" width="42" alt="创意"> | 创意 | 自由建设和调整，不受运营额度限制 |
| <img src="docs/icons/plane.png" width="42" alt="起降分"> | 起降分 | 下方数字是本局起飞和降落次数之和 |

### 施工工具

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/taxi.png" width="42" alt="滑行道"> | 滑行道 | 从跑道拖到机坪，交叉口可通行 |
| <img src="docs/icons/straight_taxi.png" width="42" alt="直线"> | 直线 | 拖动时只取起点和终点 |
| <img src="docs/icons/free_taxi.png" width="42" alt="自由"> | 自由 | 跟随拖动轨迹转弯 |
| <img src="docs/icons/bridge.png" width="42" alt="登机廊桥"> | 登机廊桥 | 在航站楼或指廊边添加直接登机位 |
| <img src="docs/icons/grow.png" width="42" alt="新航站楼"> | 新航站楼 | 选模板再点空地，邻楼相贴会自动连廊 |
| <img src="docs/icons/apron.png" width="42" alt="露天位"> | 露天位 | 点空地放置并接通滑行道，用接驳车上下客 |
| <img src="docs/icons/pier.png" width="42" alt="指廊"> | 指廊 | 从楼边拖出，独立放置可建卫星厅 |
| <img src="docs/icons/corridor.png" width="42" alt="连廊"> | 连廊 | 在指廊工具中选连廊，从一座楼拖到另一座楼，每份可建 5 格 |
| <img src="docs/icons/runway.png" width="42" alt="跑道"> | 跑道 | 从起点拖向终点，运营模式需额度 |
| <img src="docs/icons/extend.png" width="42" alt="延长"> | 延长 | 选跑道端点往外拖，每端独立限长四分之一 |
| <img src="docs/icons/parallel.png" width="42" alt="新增跑道"> | 新增跑道 | 获得新增额度后在空地拖建 |
| <img src="docs/icons/hangar.png" width="42" alt="机库"> | 机库 | 接通滑行道后最多容纳三架驻场飞机 |
| <img src="docs/icons/renew.png" width="42" alt="升级"> | 升级 | 选择旧楼再确认翻新，运营模式后续升级可扩建 |
| <img src="docs/icons/erase.png" width="42" alt="拆除"> | 拆除 | 点击设施移除，极限模式禁用 |
| <img src="docs/icons/locked.png" width="42" alt="锁定"> | 锁定 | 当前条件或额度不足 |
| <img src="docs/icons/mirror.png" width="42" alt="镜像"> | 镜像 | 创意模式选原楼，再点对面的空地 |
| <img src="docs/icons/shuttle.png" width="42" alt="接驳车"> | 接驳车 | 为卫星厅指定地面接送 |

### 交通设施

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/transit.png" width="42" alt="公共交通"> | 公共交通 | 打开枢纽、铁路和码头工具 |
| <img src="docs/icons/hub.png" width="42" alt="航空枢纽"> | 航空枢纽 | 为选中航站楼添加换乘建筑 |
| <img src="docs/icons/metro.png" width="42" alt="地铁"> | 地铁 | 放置车站后从边缘接线，也可作卫星厅单轨 |
| <img src="docs/icons/rail.png" width="42" alt="高铁"> | 高铁 | 布置高铁站，选择同层轨道接入 |
| <img src="docs/icons/regional.png" width="42" alt="普铁"> | 普铁 | 切换为普通铁路服务 |
| <img src="docs/icons/cargo.png" width="42" alt="货运码头"> | 货运码头 | 在支持的海岸安排货运 |
| <img src="docs/icons/ferry.png" width="42" alt="客运码头"> | 客运码头 | 选择海岸位置开通客运 |
| <img src="docs/icons/ground.png" width="42" alt="地面"> | 地面 | 线路须绕开跑道与航站楼 |
| <img src="docs/icons/high.png" width="42" alt="高架"> | 高架 | 在地面上方铺设，仍需避让机场建筑 |
| <img src="docs/icons/underground.png" width="42" alt="地下"> | 地下 | 可从航站楼和跑道下方穿过 |

### 等级与频率

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/one.png" width="42" alt="一级"> | 一级 | 低班次或小型码头 |
| <img src="docs/icons/two.png" width="42" alt="二级"> | 二级 | 中班次或中型码头 |
| <img src="docs/icons/three.png" width="42" alt="三级"> | 三级 | 高班次或大型码头 |
| <img src="docs/icons/center.png" width="42" alt="市中心"> | 市中心 | 地图中的核心城区标记 |

### 地图和编辑标记

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/plus.png" width="42" alt="加号"> | 加号 | 选中工具后点相应位置添加设施 |
| <img src="docs/icons/move.png" width="42" alt="移动手柄"> | 移动手柄 | 创意模式拖动已建航站楼中心 |
| <img src="docs/icons/rotate.png" width="42" alt="旋转环"> | 旋转环 | 拖动环上的蓝色手柄调整朝向 |
| <img src="docs/icons/jam.png" width="42" alt="拥堵"> | 拥堵 | 橙红圆圈表示被前机挡住已满 5 秒 |
| <img src="docs/icons/road.png" width="42" alt="道路节点"> | 道路节点 | 长按路网后拖动改变接法 |
| <img src="docs/icons/port.png" width="42" alt="轨道端点"> | 轨道端点 | 从地图两侧拖到同种同层车站 |
| <img src="docs/icons/exchange.png" width="42" alt="天地换乘"> | 天地换乘 | 相邻的高架站与地下站接线后出现 |
| <img src="docs/icons/outgoing.png" width="42" alt="滑行道提示"> | 滑行道提示 | 检查从机位到跑道的通路 |

### 模板与密度

| 图标 | 名称 | 用法 |
| --- | --- | --- |
| <img src="docs/icons/shape0.png" width="42" alt="直线航站楼"> | 直线航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape1.png" width="42" alt="L 型航站楼"> | L 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape2.png" width="42" alt="T 型航站楼"> | T 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape3.png" width="42" alt="U 型航站楼"> | U 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape4.png" width="42" alt="X 型航站楼"> | X 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape5.png" width="42" alt="Y 型航站楼"> | Y 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape6.png" width="42" alt="H 型航站楼"> | H 型航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape7.png" width="42" alt="梳状航站楼"> | 梳状航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape8.png" width="42" alt="双翼航站楼"> | 双翼航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/shape9.png" width="42" alt="五星航站楼"> | 五星航站楼 | 选择该轮廓后点击地图摆放 |
| <img src="docs/icons/hut0.png" width="42" alt="方形枢纽"> | 方形枢纽 | 创意模式中选择枢纽外形 |
| <img src="docs/icons/hut1.png" width="42" alt="圆形枢纽"> | 圆形枢纽 | 创意模式中选择枢纽外形 |
| <img src="docs/icons/hut2.png" width="42" alt="十字枢纽"> | 十字枢纽 | 创意模式中选择枢纽外形 |
| <img src="docs/icons/space0.png" width="42" alt="低密度"> | 低密度 | 调整桥位排列密度 |
| <img src="docs/icons/space1.png" width="42" alt="中密度"> | 中密度 | 调整桥位排列密度 |
| <img src="docs/icons/space2.png" width="42" alt="高密度"> | 高密度 | 调整桥位排列密度 |

## 代码与部署

- `Airfield/` 为 Godot 4.7.2 工程，导入 `project.godot` 即可运行。安装同版本导出模板后使用 Web、Windows 和 macOS 预设导出。
- `web/` 为可直接发布的单线程 Web 构建。运行 `python -m http.server 8080 --directory web` 后打开 http://localhost:8080/ 。不要直接双击 HTML。
- 重新构建时运行 `godot --headless --path Airfield --export-release Web ../web/game.html`，保留外层 `web/index.html` 以适配横竖屏。将更新的 web 目录一起提交。
- 仓库 Settings → Pages 选择 GitHub Actions。推送 main 后，工作流仅发布 web 目录。
- 地形基于 ESA WorldCover、OpenStreetMap 和 OurAirports 的资料。选址、建筑与飞行规则为游戏抽象，不用于导航或规划。详见 [数据来源与署名](web/NOTICE.txt)、[字体许可](web/OFL.txt)、[Godot 许可](web/Godot-LICENSE.txt) 和 [第三方声明](web/Godot-COPYRIGHT.txt)。

