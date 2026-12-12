import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:focus_n_flow/models/study_task.dart';
import 'package:focus_n_flow/models/user_profile.dart';
import 'package:focus_n_flow/services/earliest_deadline_scheduler.dart';
import 'file:///C:/Users/parsh/AppData/Local/Temp/focusnflow-final-qa-20261211/tool/scheduler_evaluation.dart' as original;

final anchor = DateTime(2026, 12, 7, 15);
final output = Directory(r'C:\MAD\proj02\boomers-focusnflow\evidence\05_scheduling_algorithms\benchmark_results');
StudyWindow w(int start, int end, [int day=1]) => StudyWindow(weekday:day,startMinute:start,endMinute:end);
StudyTask t(String id,int minutes,{int dueMinute=1080,int dueDay=7,List<String> deps=const [],bool completed=false,int importance=2,int difficulty=2}) => StudyTask(id:id,title:id,dueAt:DateTime(2026,12,dueDay,dueMinute~/60,dueMinute%60),durationMinutes:minutes,completed:completed,prerequisiteIds:deps,importance:importance,difficulty:difficulty);
typedef Scenario = ({String name,List<StudyTask> tasks,List<StudyWindow> availability,int breakAfter});
Scenario sc(String name,List<StudyTask> tasks,List<StudyWindow> windows,{int breakAfter=0}) => (name:name,tasks:tasks,availability:windows,breakAfter:breakAfter);
Map<String,Object?> taskMap(StudyTask t) => {'id':t.id,'title':t.title,'dueAt':t.dueAt.toIso8601String(),'durationMinutes':t.durationMinutes,'completed':t.completed,'prerequisiteIds':t.prerequisiteIds,'importance':t.importance,'difficulty':t.difficulty};
Map<String,Object?> inputMap(Scenario s) => {'name':s.name,'now':anchor.toIso8601String(),'tasks':s.tasks.map(taskMap).toList(),'availability':s.availability.map((x)=>x.toMap()).toList(),'breakAfterMinutes':s.breakAfter};
Map<String,Object?> metrics(Scenario scenario,String algorithm,StudySchedule result,bool? limit,List<int> runtimes) {
  var overlaps=0,late=0,deps=0;
  final daily=<String,int>{};
  for(var i=0;i<result.blocks.length;i++) {
    final b=result.blocks[i];
    final day=b.start.toIso8601String().substring(0,10);
    daily[day]=(daily[day]??0)+b.end.difference(b.start).inMinutes;
    if(b.end.isAfter(b.task.dueAt)) late++;
    for(final c in result.blocks.skip(i+1)) {if(b.start.isBefore(c.end)&&c.start.isBefore(b.end)) overlaps++;}
    for(final id in b.task.prerequisiteIds) {
      if(!scenario.tasks.any((x)=>x.id==id&&x.completed)&&!result.blocks.any((x)=>x.task.id==id&&!x.end.isAfter(b.start))) deps++;
    }
  }
  final eligible=scenario.tasks.where((x)=>!x.completed).length;
  final onTime=result.blocks.where((x)=>!x.end.isAfter(x.task.dueAt)).length;
  runtimes.sort();
  return {'scenario':scenario.name,'algorithm':algorithm,'eligibleTasks':eligible,'scheduledBeforeDeadline':onTime,'deadlineCompletionPercent':eligible==0?null:100*onTime/eligible,'unscheduledCount':result.unscheduled.length,'unscheduledMinutes':result.unscheduled.where((x)=>x.durationMinutes>0).fold<int>(0,(v,x)=>v+x.durationMinutes),'busiestDayMinutes':busiestDayMinutes(result.blocks),'dailyWorkload':daily,'overlaps':overlaps,'deadlineViolations':late,'prerequisiteViolations':deps,'runtimeMedianMicroseconds':runtimes[15],'runtimeSamplesMicroseconds':runtimes,'searchLimitReached':limit,'unscheduledReasons':result.unscheduledReasons,'blocks':[for(final b in result.blocks){'taskId':b.task.id,'start':b.start.toIso8601String(),'end':b.end.toIso8601String()}]};
}
void main() {
  test('Reproducible scheduler audit and applicable scheduling invariants',() {
    original.main();
    final classProfile=UserProfile(uid:'fictional',displayName:'QA',courseIds:[],allowGroupContact:false,availability:[w(960,1080)],classBlocks:[w(990,1050)]);
    final scenarios=<Scenario>[
      sc('Normal',[t('outline',30),t('draft',60,deps:['outline']),t('quiz',30,dueMinute:1020)],[w(960,1080)]),
      sc('Exact fit',[t('a',30,dueMinute:1020)],[w(990,1020)]),
      sc('Tight deadline',[t('a',30,dueMinute:930)],[w(900,960)]),
      sc('Insufficient time',[t('a',30),t('b',30)],[w(990,1020)]),
      sc('Missing estimate',[t('missing',0),t('valid',30)],[w(960,1080)]),
      sc('Conflicting deadlines',[t('a',60,dueMinute:960),t('b',60,dueMinute:960)],[w(900,960)]),
      sc('Circular prerequisites',[t('a',30,deps:['b']),t('b',30,deps:['a'])],[w(960,1080)]),
      sc('Missing prerequisite',[t('a',30,deps:['absent'])],[w(960,1080)]),
      sc('Completed prerequisite',[t('done',30,completed:true),t('next',30,deps:['done'])],[w(960,1080)]),
      sc('Multiple prerequisites',[t('a',30),t('b',30),t('c',30,deps:['a','b'])],[w(960,1080)]),
      sc('Class conflict',[t('a',60),t('b',30)],classProfile.schedulingAvailability),
      sc('Study breaks',[t('a',30),t('b',30),t('c',30)],[w(900,1020)],breakAfter:60),
      sc('Priority and difficulty',[t('low',60,importance:1,difficulty:1),t('high',60,importance:3,difficulty:3)],[w(900,960)]),
      sc('Daily balancing',[t('a',30,dueDay:8),t('b',30,dueDay:8)],[w(960,1020),w(960,1020,2)]),
      sc('Multiple days',[t('a',60,dueDay:9),t('b',60,dueDay:9),t('c',60,dueDay:9)],[w(960,1020),w(960,1020,2),w(960,1020,3)]),
      sc('Overdue',[t('old',30,dueMinute:840),t('current',30)],[w(900,1020)]),
      sc('Beyond horizon',[t('future',30,dueDay:16)],[w(960,1080)]),
      sc('No availability',[t('a',30)],[]),
      sc('Invalid windows',[t('a',30)],[w(1000,900),w(-1,30),w(900,1500)]),
      sc('Overlapping windows',[t('a',60),t('b',30),t('c',30)],[w(960,1020),w(990,1050)]),
      sc('Large task set and limit',[for(var i=0;i<70;i++)t('task_${i.toString().padLeft(2,'0')}',1)],[w(900,1080)]),
      sc('Search benefit',[t('outline',30,dueMinute:1020),t('practice',60,dueMinute:1035),t('draft',30,dueMinute:1050,deps:['outline'])],[w(900,960),w(990,1050)]),
      sc('Search equal baseline',[t('a',30)],[w(990,1020)]),
    ];
    final inputs=scenarios.map(inputMap).toList();
    final originalInputs=jsonEncode(inputs);
    final results=<Map<String,Object?>>[];
    for(final scenario in scenarios) {
      for(final algorithm in ['EDF','Slack','Prerequisite-aware','Bounded search']) {
        StudySchedule run()=> algorithm=='Bounded search'?scheduleWithBoundedSearch(tasks:scenario.tasks,availability:scenario.availability,now:anchor,breakAfterMinutes:scenario.breakAfter).schedule:scheduleByEarliestDeadline(tasks:scenario.tasks,availability:scenario.availability,now:anchor,prioritizeBySlack:algorithm=='Slack',respectPrerequisites:algorithm=='Prerequisite-aware');
        final measured=run();
        final samples=<int>[];
        for(var i=0;i<31;i++) {final watch=Stopwatch()..start();run();watch.stop();samples.add(watch.elapsedMicroseconds);}
        final limit=algorithm=='Bounded search'?scheduleWithBoundedSearch(tasks:scenario.tasks,availability:scenario.availability,now:anchor,breakAfterMinutes:scenario.breakAfter).hitLimit:null;
        final record=metrics(scenario,algorithm,measured,limit,samples); results.add(record);
        expect(record['overlaps'],0,reason:'${scenario.name} $algorithm');
        expect(record['deadlineViolations'],0,reason:'${scenario.name} $algorithm');
        if(algorithm=='Prerequisite-aware'||algorithm=='Bounded search') expect(record['prerequisiteViolations'],0,reason:'${scenario.name} $algorithm');
        expect(measured.blocks.any((b)=>b.task.completed),false);
      }
    }
    final before=jsonEncode(scenarios.map(inputMap).toList());
    final sensitivity=runSensitivityAnalysis(tasks:scenarios.first.tasks,availability:scenarios.first.availability,now:anchor);
    expect(jsonEncode(scenarios.map(inputMap).toList()),before);
    expect(jsonEncode(scenarios.map(inputMap).toList()),originalInputs);
    output.createSync(recursive:true);
    File('${output.path}/scenario_inputs.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(inputs));
    File('${output.path}/measured_results.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert(results));
    File('${output.path}/sensitivity_results.json').writeAsStringSync(const JsonEncoder.withIndent('  ').convert([for(final x in sensitivity){'label':x.label,'scheduled':x.schedule.blocks.length,'unscheduled':x.schedule.unscheduled.length,'peakMinutes':busiestDayMinutes(x.schedule.blocks),'hitLimit':x.hitLimit}]));
    print('QA audit: ${scenarios.length} scenarios, ${results.length} algorithm records. Immutable inputs verified. Median of 31 post-warmup runs.');
  },timeout:const Timeout(Duration(minutes:10)));
}
