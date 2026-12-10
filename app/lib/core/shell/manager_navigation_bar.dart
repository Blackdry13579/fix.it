import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../theme/app_text.dart';

class ManagerNavigationBar extends StatelessWidget {
  const ManagerNavigationBar({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.labels,
    this.icons = const [
      LucideIcons.house,
      LucideIcons.clipboardList,
      LucideIcons.wrench,
      LucideIcons.userRound,
    ],
  });
  final int selected;
  final ValueChanged<int> onSelected;
  final List<String> labels;
  final List<IconData> icons;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 65,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final activeWidth =
                  (constraints.maxWidth - (icons.length - 1) * 44).clamp(
                    80.0,
                    137.0,
                  );
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  for (var i = 0; i < icons.length; i++)
                    Semantics(
                      button: true,
                      selected: selected == i,
                      label: labels[i],
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: () => onSelected(i),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween<double>(end: selected == i ? 1 : 0),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeInOutCubic,
                          builder: (context, progress, _) => Container(
                            height: 43,
                            width: 44 + (activeWidth - 44) * progress,
                            decoration: BoxDecoration(
                              color: Color.lerp(
                                Colors.transparent,
                                const Color(0xFFF4D329),
                                progress,
                              ),
                              borderRadius: BorderRadius.circular(28),
                            ),
                            clipBehavior: Clip.hardEdge,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icons[i],
                                  size: 21,
                                  color: Color.lerp(
                                    const Color(0xFF777777),
                                    const Color(0xFF171717),
                                    progress,
                                  ),
                                ),
                                if (progress > 0)
                                  Flexible(
                                    child: ClipRect(
                                      child: Align(
                                        alignment: Alignment.centerLeft,
                                        widthFactor: progress,
                                        child: Opacity(
                                          opacity: progress,
                                          child: Padding(
                                            padding: const EdgeInsets.only(
                                              left: 7,
                                            ),
                                            child: Text(
                                              labels[i],
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: AppText.body(
                                                11,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
