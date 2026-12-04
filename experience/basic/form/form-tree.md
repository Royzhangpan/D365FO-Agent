# 树形控件（Tree）

- **适用**：AX 2009 `FormTreeControl`（BOM 结构、项目层级、科目树）
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.5（书页 355–361）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

要把父子结构的表（`TreeId` + `ParentId`）显示成可展开的树，并支持拖动改父级、改名。

## 标准参考

开发前先看标准窗体 `tutorial_Form_TreeControl`，它是树控件的官方样板。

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
- `addNode(parentIdx, recId)`：`SysFormTreeControl::addTreeItem(g_tree, _parentIdx, _recid, 0, true)`，返回新节点索引作为下层的 `parentIdx`。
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

## 坑

1. 不加 `lock()/unLock()`：大树上百节点会肉眼可见地卡。
2. 递归查询写不好会变成 N+1 查询（每节点一次 `select`）——按层取或一次性取全量在内存里组装。
3. 拖动改父级必须校验环路（不能把节点拖到自己的子孙下），否则树结构坏掉后窗体直接死循环。
4. 树的节点值建议存 `RecId`（`addTreeItem` 的 `_data` 参数），别用字符串名称做键——改名后就找不到节点了。

## 代码

`code/xpp-book-form-images-tree.xpp`（`AXD_BuildTree` 完整骨架）
