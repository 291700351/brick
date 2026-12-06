# brick_localization

`brick_localization` 为 Brick packages 提供集中管理的运行时文案，当前内置简体中文和英语，并为后续语言扩展提供统一入口。

## 安装

```yaml
dependencies:
  brick_localization:
    path: packages/brick_localization
```

使用 monorepo 以外的本地检出时，将 `path` 改为此 package 的实际目录。

## 配置 Flutter 应用

在 `MaterialApp` 中加入 Brick 的 delegates 和支持语言。可继续合并应用自身的 delegates 与 locale：

```dart
MaterialApp(
  localizationsDelegates: BrickLocalizations.localizationsDelegates,
  supportedLocales: BrickLocalizations.supportedLocales,
  home: const MyHomePage(),
)
```

应用已有其他 delegates 时，将 `BrickLocalizations.delegate` 加入现有列表，并确保同时配置 Flutter 的 Material、Widgets 和 Cupertino delegates。

## 读取文案

```dart
final text = BrickLocalizations.of(context).text(BrickMessage.retry);
```

未接入 `MaterialApp` 本地化时使用简体中文作为默认语言。尚未支持的 locale 也会回退到简体中文。
