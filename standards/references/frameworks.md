# 代码模式与框架

## 可测试性设计原则
1. **解耦**：方法不同时封装数据来源定义（处理什么）和处理逻辑（怎么处理）；通过参数/parm 方法解耦，保证可复用。
2. **单一职责（SRP）**：一个方法只有一个变更理由（例：不要在同一个方法里既生成报表又打印报表）。
3. **清晰方法签名**：名称+参数足以让开发者推断方法行为。

## SysExtension（类层次实例化，推荐替代构造器 switch）
- 禁止在基类 construct 方法中用 switch/if 实例化派生类（封闭扩展能力）。
- 标准做法：
  1. 新建继承 `SysAttribute` 的属性类，携带标识参数；
  2. 派生类标注该属性；
  3. 基类构造器用 `SysExtensionAppClassFactory::getClassFromSysAttribute()` 完全解耦。
- 需要向派生类传附加参数：≤5 个用 `SysExtensionGenericInstantiation`；>5 个自定义继承 `SysExtAppClassDefaultInstantiation` 的实例化类，作为第 3 参传入。

## Feature Management（功能开关）
- 所有 F/R/I DD 默认 Feature Management 控制（Task 的 Is Feature 字段指示豁免）。
- 每个 FDD 一个功能类，命名 `<FDD名>Feature`（如 `HSO_FDD001_DevStandardsFeature`），实现 `IFeatureMetadata` + `IFeatureLifecycle`：
  - `[ExportAttribute(identifierstr(Microsoft.Dynamics.ApplicationPlatform.FeatureExposure.IFeatureMetadata)), InternalUseOnlyAttribute]`
  - 单例 `instance()`；`module()`、`label()`、`summary()`、`learnMoreUrl()`、`isEnabledByDefault()`、`canDisable()` 均 `[Hookable(false)]`；
  - 静态 `isEnabled()` 调 `FeatureStateProvider::isFeatureEnabled(...)`；
  - `featureStage()` 返回 `FeatureLifecycleStage::Released`。
- 可在字段/菜单项/菜单上设置 `Feature class` 属性实现显示隐藏；**禁用功能不清数据**，代码中必须始终调用 `isEnabled()` 判断。
- 构建后到 Feature Management 工作区点 Check for updates 刷新。

## SysOperation
- 新增可能需要批处理的功能一律用 SysOperation（MVC：Service/Contract/UIBuilder），替代 RunBase。
- 契约类字段带 `DataMemberAttribute` 且可序列化。

## 'IN' 操作符
- 同字段多值过滤用 `where field IN <container>` 替代连续 OR。

## SysDa
- 需要可扩展的动态查询时用 SysDa 替代不可扩展的静态 select（各部分可分别挂钩扩展）。

## 单元测试
- 逻辑按可自动测试原则编写（解耦/SRP/清晰签名）；优先使用 SysTest/ATL。
