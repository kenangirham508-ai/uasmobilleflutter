
import 'package:flutter/material.dart';
import 'db_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.deepPurple,
      ),
      home: Splash(),
    );
  }
}

class Splash extends StatefulWidget {
  @override
  _SplashState createState() => _SplashState();
}

class _SplashState extends State<Splash> {
  check() async {
    final pref = await SharedPreferences.getInstance();
    bool login = pref.getBool('login') ?? false;
    Navigator.pushReplacement(context,
      MaterialPageRoute(builder: (_) => login ? Home() : Login()));
  }

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(seconds: 2), check);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Colors.deepPurple, Colors.pink])
        ),
        child: Center(
          child: Text('ColorTask Pro',
            style: TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
}

class Login extends StatelessWidget {
  final u = TextEditingController();
  final p = TextEditingController();
  final db = DBHelper();

  login(BuildContext c) async {
    final res = await db.login(u.text, p.text);
    if (res.isNotEmpty) {
      final pref = await SharedPreferences.getInstance();
      pref.setBool('login', true);
      Navigator.pushReplacement(c, MaterialPageRoute(builder: (_) => Home()));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('Login', style: TextStyle(fontSize: 24)),
            TextField(controller: u, decoration: InputDecoration(labelText: 'Username')),
            TextField(controller: p, obscureText: true, decoration: InputDecoration(labelText: 'Password')),
            SizedBox(height: 20),
            ElevatedButton(onPressed: () => login(context), child: Text('Login'))
          ],
        ),
      ),
    );
  }
}

class Home extends StatefulWidget {
  @override
  _HomeState createState() => _HomeState();
}

class _HomeState extends State<Home> {
  DBHelper db = DBHelper();
  List<Map<String,dynamic>> tasks = [];
  bool grid = false;

  load() async {
    tasks = await db.getTasks();
    setState((){});
  }

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Tasks'),
        actions: [
          IconButton(
            icon: Icon(grid ? Icons.list : Icons.grid_view),
            onPressed: () => setState(() => grid = !grid),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        child: Icon(Icons.add),
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => AddEdit()));
          load();
        },
      ),
      body: grid ? GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2),
        itemCount: tasks.length,
        itemBuilder: (_, i) => taskCard(tasks[i]),
      ) : ListView.builder(
        itemCount: tasks.length,
        itemBuilder: (_, i) => taskCard(tasks[i]),
      ),
    );
  }

  Widget taskCard(Map t) => Card(
    child: ListTile(
      title: Text(t['title']),
      subtitle: Text(t['description']),
      onTap: () async {
        await Navigator.push(context,
          MaterialPageRoute(builder: (_) => AddEdit(task: t)));
        load();
      },
      trailing: IconButton(
        icon: Icon(Icons.delete, color: Colors.red),
        onPressed: () async {
          await db.deleteTask(t['id']);
          load();
        },
      ),
    ),
  );
}

class AddEdit extends StatelessWidget {
  final Map? task;
  AddEdit({this.task});
  final title = TextEditingController();
  final desc = TextEditingController();
  final db = DBHelper();

  @override
  Widget build(BuildContext context) {
    if (task != null) {
      title.text = task!['title'];
      desc.text = task!['description'];
    }
    return Scaffold(
      appBar: AppBar(title: Text(task == null ? 'Add Task' : 'Edit Task')),
      body: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: title, decoration: InputDecoration(labelText: 'Title')),
            TextField(controller: desc, decoration: InputDecoration(labelText: 'Description')),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                task == null
                  ? await db.insertTask({'title':title.text,'description':desc.text})
                  : await db.updateTask(task!['id'], {'title':title.text,'description':desc.text});
                Navigator.pop(context);
              },
              child: Text('Save'),
            )
          ],
        ),
      ),
    );
  }
}
