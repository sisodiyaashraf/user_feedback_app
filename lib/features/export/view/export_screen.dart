import 'package:flutter/material.dart';

import '../../../core/widgets/app_screen_header.dart';
import '../../../core/widgets/app_surface_card.dart';
import '../../../core/widgets/responsive_body.dart';
import '../widgets/export_sheet_content.dart';

class ExportScreen extends StatelessWidget {
  const ExportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: Navigator.of(context).canPop() ? const AppBackButton() : null,
        title: const Text('Export Feedback'),
      ),
      body: const ResponsiveBody(
        child: AppSurfaceCard(
          child: ExportSheetContent(showDragHandle: false),
        ),
      ),
    );
  }
}
