# Window 控件与图片存取

- **适用**：AX 2009 窗体里显示/保存图片（物料图、员工照片、证照扫描件）
- **来源**：《AX 2009 企业开发指南》第 7 章 7.5.3、7.5.4（书页 348–355）、7.6.4（书页 387–391）
- **隔离**：仅作编码参考；与规范冲突以规范为准

## 场景

要在窗体上给记录配图并显示：放哪里存、怎么显示、几十行 Grid 每行都要显示小图标时为什么卡。

## 两种存图方案（先选存储，再谈显示）

| 方案 | 存储位置 | 关联方式 | 适用 |
|---|---|---|---|
| `CompanyImage` 表 | 数据库（Internal 类型图片） | `RefTableId` + `RefRecId` | 简单配图、单张图，标准界面现成 |
| 文档处理 `DocuRef` + `DocuValue` | 数据库**或**文件夹（文件位置属性决定） | `RefCompanyId` + `RefTableId` + `RefRecId` + `TypeId` | 任意文档类型、多附件、扫描件 |

`CompanyImage` 快速用法：把标准 Display 菜单项 `CompanyImage` 拖到窗体的 `ButtonGroup` 里，AX 自动生成"图片"按钮，按当前记录维护/显示图片，**零代码**。

`DocuRef` 用法：
1. 建文档类型（`TypeId`），文件位置选"数据库"或"文件夹"；
2. 窗体上建 `Window` 控件（如 `wImage`），`ImageMode = Size to fit`；
3. 数据源 `active()` 里按当前记录查 `DocuRef` → 取 `DocuValue.File`（container）→ `image.setData(file)` → `wImage.image(image)`；
4. 没图就 `wImage.imageResource(0)` 并把图片组 `visible(false)`。

## 经验与坑

1. **文档类型不要硬编码字符串**：写进参数表让管理员配置——书里专门点评了"硬编码 TypeId"的写法。
2. `ImageModel/ImageMode = Size to fit` 会把图**拉伸变形**；要保比例就自己算显示尺寸（书里明确提示这是示例的简化）。
3. 图片加载放在数据源 `active()` 里，意味着**每换一行都查一次库/读一次文件**；图片大的表要加字段缓存或延迟到 Tab 激活时再加载。
4. 图片/附件的读取逻辑**抽成一个方法或类**（输入记录、输出 image），各模块共用：调用方不必知道图是存 DB 还是文件夹，换存储方式时只改一处。
5. 保存图片到文件：`WinAPI::getSaveFileName` 取路径 + 图片对象的保存方法，别在代码里拼死路径。

## 预加载图片：ImageListAppl（书 7.5.4）

Grid/Tree 上每行一个小图标（状态灯、BOM 类型）时，**不要每行 `imageResource()` 或读磁盘**：

```xpp
// 1) 建子类继承 ImageListAppl，覆盖 build()
public class AXD_ImgListAppl_ItemType extends ImageListAppl
{
    protected void build()
    {
        this.add(#ImageItem);
        this.add(#ImageService);
        this.add(#ImageBOM);
    }
}

// 2) 窗体 classDeclaration 声明实例，init 里构造并挂到控件
g_imageListAppl = new AXD_ImgListAppl_ItemType();
ItemTypeImg.imageList(g_imageListAppl.imageList());

// 3) display 方法返回索引（不读盘，只查内存表）
display ImageRes AXD_itemTypeImage()
{
    switch (this.ItemType)
    {
        case ItemType::Item    : return g_imageListAppl.image(#ImageItem);
        case ItemType::Service : return g_imageListAppl.image(#ImageService);
        default                : return g_imageListAppl.image(#ImageBOM);
    }
}
```

要点：
- 资源宏（`#ImageXxx`）来自图片资源文件，`ImageListAppl` 一次性把图标装进内存 image list，后续只取索引。
- 标准包已有现成实现（如 `ImageListAppl_Prod`），能复用就别新建。
- display 方法**不能被缓存**（见 `form-display-edit.md`），所以"每行一个 image 调用"本身就是性能瓶颈——这也是为什么强烈建议预加载。

## 代码

`code/xpp-book-form-images-tree.xpp`（DocuRef 图片显示 + ImageListAppl 子类 + 窗体下拉框图片）
