import 'package:custom_lint_builder/custom_lint_builder.dart';
import 'package:dcw_lints/src/no_raw_color.dart';
import 'package:dcw_lints/src/no_raw_text_style.dart';

/// Entry point discovered by custom_lint.
PluginBase createPlugin() => _DcwLints();

class _DcwLints extends PluginBase {
  @override
  List<LintRule> getLintRules(CustomLintConfigs configs) => [
        const NoRawColor(),
        const NoRawTextStyle(),
      ];
}
