import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'NavigationBar.dart';
import 'firebase_options.dart';
import 'package:firebase_core/firebase_core.dart';
import 'CropData.dart';
import 'CropManager.dart';
import 'package:provider/provider.dart';
import 'package:flutter_svg/svg.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CropDataManager()),
      ],
      child: const AgriPedia(),
    ),
  );
}

Future<void> _initializeNotifications() async {
  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings =
  InitializationSettings(android: initializationSettingsAndroid);
  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
}


class AgriPedia extends StatelessWidget {
  const AgriPedia({Key? key});

  @override
  Widget build(BuildContext context) {
    final GlobalKey<NavigationBarState> navigationKey = GlobalKey<NavigationBarState>();

    return MaterialApp(
      title: 'AgriPedia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(fontFamily: 'Montserrat'),
      routes: {
        '/second': (context) => MyNavigation(key: navigationKey),
      },
      home: const MyWelcomePage(),
    );
  }
}




class MyWelcomePage extends StatefulWidget {
  const MyWelcomePage({Key? key}) : super(key: key);

  @override
  State<MyWelcomePage> createState() => _MyWelcomePageState();
}

class _MyWelcomePageState extends State<MyWelcomePage> {
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 5)).then((value) => {
      FlutterNativeSplash.remove()
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: const EdgeInsets.all(0),
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          image: DecorationImage(
              image: AssetImage('assets/bg-gradient.png'), fit: BoxFit.cover),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  children: [
                    // The picture takes the free height. A Stack has no natural height,
                    // so the picture alone cannot make the page scroll.
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minHeight: 200,
                          maxHeight: 580,
                          maxWidth: 550,
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(
                              // A lower box crops the sky, so that the picture
                              // still fills the width. A very low box shows the
                              // whole picture, smaller.
                              child: LayoutBuilder(
                                builder: (context, box) => SvgPicture.asset(
                                  'assets/bg-welcome.svg',
                                  fit: box.maxHeight < box.maxWidth
                                      ? BoxFit.contain
                                      : BoxFit.cover,
                                  alignment: Alignment.bottomCenter,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Text(
                      'Monitoring Crop Growth',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Lato',
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 25,),
                    // Padding makes the text 293 wide. IntrinsicHeight ignores the
                    // width of a SizedBox, and then counts too few text lines.
                    Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: max(0, (constraints.maxWidth - 293) / 2),
                      ),
                      child: const Text(
                        'Effortlessly track and enhance crop growth with our advanced monitoring solutions.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 52.5),
                    SizedBox(
                      width: 191,
                      height: 51,
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.pushNamed(context, '/second');
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromRGBO(247, 179, 24, 1),
                        ),
                        child: const Text(
                          'Continue',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontFamily: 'Lato',
                            fontWeight: FontWeight.w700,
                            fontStyle: FontStyle.normal,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 24 + MediaQuery.paddingOf(context).bottom),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
