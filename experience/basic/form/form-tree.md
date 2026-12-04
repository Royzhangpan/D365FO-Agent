# 树形控件（Tree）

- **适用**：BOM 结构、项目层级、科目树（父子结构的表显示成可展开树）
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.5（书页 355–361）；**D365FO 形态已按标准窗体 `BOMDesigner` 实证校正**
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

要把父子结构的表（`TreeId` + `ParentId`）显示成可展开的树，并支持拖动改父级、改名。

## 标准参考

- **`BOMDesigner`（首选，D365FO 现行做法）**：窗体上的 `BOMTree` 控件 + 树逻辑全在 `BOMDesignerCtrl` 类里
- `tutorial_Form_TreeControl`：书里的入门样板，最小可运行

## 实证：BOMDesigner 的 BOMTree 控件怎么做的

对照环境中的 `ApplicationSuite` 标准实现（窗体 `BOMDesigner` + 类 `BOMDesignerCtrl`）：

| 环节 | 实际做法 |
|---|---|
| 控件 | 控件名 `BOMTree`，类型 `Tree`（X++ 里类型名是 `FormTreeControl`） |
| 控件方法 | **只挂两个**：`expanding(int _idx, FormTreeExpand _action, anytype _data)`（返回 boolean，可阻止展开）、`selectionChanged(FormTreeItem _oldItem, FormTreeItem _newItem, FormTreeSelect _how)` |
| 逻辑归属 | 窗体成员 `BOMDesignerCtrl bomDesignerCtrl;`，树的一切（建节点、改父级、图标、文本）都在类里，窗体方法只转发 |
| 建根 | `insertTopNode()` 返回根节点 idx |
| 展开 | `expanding` 里调 `expandNode(int _nodeIdx)`，内部按需 `buildOneNode(int _parentNodeId, BOMId _bomId, ItemId _itemId, EcoResItemConfigurationName _configId, boolean _recursive = false)` |
| 节点来源 | 层级数据先落临时表 `TmpBOMRouteTree`（`parmTmpBOMRouteTree`），文本由 `formatTxt(TmpBOMRouteTree)` 拼 |
| 节点文本/图标 | `nodeTxt()` / `nodeImage()` / `topNodeTxt()` / `topNodeImage()` + `imageList()` / `imageListState()`（状态图标），叠加标记用 `SysFormTreeControl::setOverlayImage(...)` |
| 拖放 | 三个成员记落点：`parmCurDropNode`、`curParentNodeIdx`、`curNodeIdxToInsertAfter`；校验 `canMoveNode(int _moveNode, int _dropNode)`；执行 `insertBOM(BOM _bom, int _nodeIdx, int _parentNodeIdx, int _nodeIdxToInsertAfter, boolean _doSelectNode = true)`，拖动落点语义靠这三个参数表达（放到某节点上 / 成为子节点 / 插到某节点之后） |

**要点**：
- 生产级树控件的重点是**懒加载**：只在 `expanding` 里建这一层的子节点，不在 `init` 里全量递归。全量构建只适合数据集小且固定的树（如科目树）。
- 叶子节点不要传 `_children = true`，否则会显示一个永远展不开的 "+"。
- `selectionChanged` 拿的是 `FormTreeItem` 对象，不是索引——取节点数据用 `_newItem.data()`，取索引用 `_newItem.idx()`。

**`expanding` 的 `_action` 参数（易踩坑）**：类型是系统枚举 `FormTreeExpand`，属于**底层枚举，只能在 AOT 查看**（VS 代码补全不提示，别以为是写错了）。共 4 个值：

| 值 | 含义 |
|---|---|
| `Collapse` | 折叠 |
| `Expand` | 展开（首次点 "+"） |
| `Toggle` | 展开/折叠切换（双击整行、点箭头等） |
| `CollapseReset` | **用途未确认**——环境里找不到使用场景，不要依赖它的行为 |

懒加载判断**不要只写 `_action == FormTreeExpand::Expand`**——用户双击整行走 `Toggle`，会漏填充。稳妥写法是排除 `Collapse`（见 `_action != FormTreeExpand::Collapse`），再叠加"该节点是否已填充"的判断兜底。

## 封装套路（UI 与逻辑分离）

树的构建代码不放窗体方法里，抽成类、把控件句柄传进去——窗体只负责"给控件"，类负责"填数据"，其他窗体可直接复用：

```xpp
class AXD_BuildTree
{
    FormTreeControl g_tree;
    AXD_TreeID      g_treeId;
}
```

- `new(FormTreeControl _formTreeControl, AXD_TreeID _treeId = "")`：构造时传入控件与树标识。
- `addNode(parentIdx, recId)`：用 `SysFormTreeControl::addTreeItem(...)`，返回新节点索引作为下层的 `parentIdx`。
  **真实签名**（已按 `ApplicationPlatform` 里的 `SysFormTreeControl` 元数据核对）：

  ```
  static TreeItemIdx addTreeItem(
      FormTreeControl _formTreeControl,
      LabelType       _name,          // 节点显示文本（必填，常被漏掉）
      TreeItemIdx     _parentIdx,     // 0 = 根层
      anytype         _data,          // 节点值，建议放 RecId
      ImageRes        _imageRes       = 0,
      boolean         _children       = false,   // 是否有子节点 → 决定显示 "+"
      ImageRes        _stateImage     = 0,       // 状态图标
      int             _formTreeAdd    = FormTreeAdd::Last,
      Map             _selectionMap   = null);
  ```
  书里写成 `addTreeItem(g_tree, _parentIdx, _recid, 0, true)` 是**错的**：第二个参数是文本 `_name`，漏掉它整串参数都会错位。
- `buildTree()`：
  - `g_tree.deleteAll();` 清空
  - `g_tree.lock();` 锁定重绘（**批量插入必须加，否则逐节点刷新会闪屏+慢**）
  - 用 `while select ... notexists join` 先取根节点、再逐层取子节点
  - `SysFormTreeControl::expandTree(g_tree, idx)` 展开指定节点
  - `g_tree.unLock(true);` 解锁并一次性重绘

## 窗体侧接入

1. `classDeclaration`（`extends ObjectRun`）里声明树的构建类实例；
2. `init()` 里 `g_buildTree = new AXD_BuildTree(FormTreeControl);`
3. **不要在 `init` 里建树**——放到 Tab 的 `tabChanged()` 里，判断 `if (tpTree.isActivePage())` 再构建（懒加载，打开窗体不进这个页就不查库）；
4. 控件 `Width/Height` 设 `Column width/Column height`，随窗体缩放。

## 节点编辑（拖动 + 改名）

| 设置 | 值 |
|---|---|
| 树控件 `DragDrop` | `Manual`（自己接管拖放） |
| 树控件 `EditLabels` | `Yes`（允许就地改名） |

配套在类里实现：`canMove()`（是否允许移动）、`move(fromRecId, toRecId)`（`ttsbegin/ttscommit` 里改 `ParentId`）、`beginDrag()`、`dragOver()`、`stateDropHilite()`、`drop()`、`endLabelEdit()`。窗体的树控件方法只做转发。

**BOMDesigner 的拖放落点模型**（照抄这个结构，比自己发明一套稳）：

- 拖放过程中把落点记在类的成员里：`parmCurDropNode`（悬停节点）、`curParentNodeIdx`（将成为的父节点）、`curNodeIdxToInsertAfter`（同级插入位置）；
- 落点合法性只问一个方法：`canMoveNode(int _moveNode, int _dropNode)`，它同时覆盖"目标不允许挂子节点""不能拖到自己子孙下"这两类校验；
- 真正落地是一个方法：`insertBOM(_bom, _nodeIdx, _parentNodeIdx, _nodeIdxToInsertAfter, _doSelectNode)`——三个 index 一起传，语义就是"插到哪个节点下、排在哪个节点后面"。
- 配套有 `nodeCanHaveBOM()` / `itemCanHaveBOM()` 判断"这个节点/物料能不能挂 BOM"，展开与拖放共用。

## 坑

1. 不加 `lock()/unLock()`：大树上百节点会肉眼可见地卡。
2. 递归查询写不好会变成 N+1 查询（每节点一次 `select`）——按层取或一次性取全量在内存里组装。
3. 拖动改父级必须校验环路（不能把节点拖到自己的子孙下），否则树结构坏掉后窗体直接死循环。
4. 树的节点值建议存 `RecId`（`addTreeItem` 的 `_data` 参数），别用字符串名称做键——改名后就找不到节点了。
5. **明明有子节点却显示不出 "+"**：`addTreeItem` 的 `_children` 传了 `false`。懒加载场景必须传 `true` 占位，等 `expanding` 时才真正插子节点；反过来叶子节点传 `true` 会留下永远展不开的 "+"。
6. **全量构建 vs 懒加载选错**：数据量大还全量递归，窗体打开就卡；用 `expanding` 按层建（BOMDesigner 就是这么做的），但要注意 `expanding` 会被反复触发，必须能识别"该节点已填充过"，否则每次折叠再展开都重复插节点。
7. `selectionChanged` 的参数是 `FormTreeItem` 对象不是索引——照索引写法（`g_tree.getItem(_idx)`）会编译不过。

## 代码

`code/xpp-book-form-images-tree.xpp`（`AXD_BuildTree` 全量构建骨架 + `expanding` 懒加载骨架）
