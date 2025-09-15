import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

import 'package:app/general/general.dart';
import 'package:app/polls/polls.dart';
import 'package:app/utils.dart';

class StandardPollForm extends StatefulWidget {
  const StandardPollForm({super.key, required this.eventId});
  final int eventId;

  @override
  State<StandardPollForm> createState() => _StandardPollFormState();
}

class _StandardPollFormState extends State<StandardPollForm> {
  final _titleController = TextEditingController();
  final List<TextEditingController> _optionsControllers = [
    TextEditingController(),
    TextEditingController()
  ];
  bool _valid = false;
  bool _multipleChoice = true;
  //bool quantified = false;

  @override
  void initState() {
    super.initState();
    _titleController.addListener(_controllersListener);
    for (var c in _optionsControllers) {
      c.addListener(_controllersListener);
    }
  }

  @override
  void dispose() {
    _titleController.removeListener(_controllersListener);
    _titleController.dispose();
    for (var c in _optionsControllers) {
      c.removeListener(_controllersListener);
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final localization = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    return BlocListener<PollsBloc, PollsState>(
        listener: (context, state) {
          switch (state.status) {
            case PollStatus.pollSuccess:
              Navigator.pop(context);
              Navigator.pop(context);
              break;
            case PollStatus.error:
              showErrorSnackBar(localization.errorOccurred, messenger, colors);
              break;
            default:
          }
        },
        child: ColorSwap(
            child: Scaffold(
          appBar: AppBar(
            title: Text(localization.pollFormTitle),
            actions: [
              Padding(
                  padding: const EdgeInsets.only(right: 20),
                  child: BlocSelector<PollsBloc, PollsState, bool>(
                      selector: (state) => state.status == PollStatus.loading,
                      builder: (context, isLoading) => isLoading
                          ? const CircularProgressIndicator()
                          : IconButton(
                              style: ButtonStyle(
                                  backgroundColor: WidgetStatePropertyAll(_valid
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey)),
                              icon: const Icon(Icons.check),
                              color: colors.onPrimary,
                              onPressed: _valid
                                  ? () {
                                      final options = <PollOption>[];
                                      for (var oc in _optionsControllers) {
                                        if (oc.text.isNotEmpty) {
                                          // id and pollId will be ignored by the backend
                                          var op = PollOption(
                                              id: 0, pollId: 0, name: oc.text);
                                          options.add(op);
                                        }
                                      }
                                      context.read<PollsBloc>().add(PollsCreate(
                                          eventId: widget.eventId,
                                          title: _titleController.text,
                                          pollType: PollType.standard,
                                          multipleChoice: _multipleChoice,
                                          options: options));
                                    }
                                  : null)))
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.only(left: 30, right: 30, bottom: 30),
            child: ListView(
              children: [
                const Padding(padding: EdgeInsets.all(20)),
                Text(localization.pollFormQuestionLabel,
                    style: Theme.of(context).textTheme.titleMedium),
                TextField(
                    controller: _titleController,
                    textCapitalization: TextCapitalization.sentences,
                    autofocus: true,
                    decoration: InputDecoration(
                        hintText: localization.pollFormQuestionHint)),
                const Padding(padding: EdgeInsets.all(20)),
                Text(localization.pollFormOptionsLabel,
                    style: Theme.of(context).textTheme.titleMedium),
                Padding(
                    padding: const EdgeInsets.only(left: 20),
                    child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: _optionsControllers
                            .map((controller) => TextField(
                                  controller: controller,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                      hintText: "+ ${localization.add}"),
                                ))
                            .toList())),
                const Padding(padding: EdgeInsets.all(20)),
                Row(
                  children: [
                    Expanded(
                        child: Text(localization.pollFormMultipleChoiceLabel)),
                    Switch(
                        value: _multipleChoice,
                        onChanged: (value) {
                          setState(() {
                            _multipleChoice = value;
                          });
                        })
                  ],
                )
              ],
            ),
          ),
        )));
  }

  void _controllersListener() {
    int emptyFields = 0;
    TextEditingController? toRemove;
    for (var c in _optionsControllers) {
      if (c.text.isEmpty) {
        emptyFields++;
        if (emptyFields > 1) {
          toRemove = c;
        }
      }
    }
    setState(() {
      _valid = _optionsControllers.length - emptyFields >= 2 &&
          _titleController.text.isNotEmpty;
    });
    if (toRemove != null && _optionsControllers.length > 2) {
      setState(() {
        toRemove!.removeListener(_controllersListener);
        toRemove.dispose();
        _optionsControllers.remove(toRemove);
      });
    }
    if (emptyFields == 0) {
      setState(() {
        final newController = TextEditingController();
        newController.addListener(_controllersListener);
        _optionsControllers.add(newController);
      });
    }
  }
}
