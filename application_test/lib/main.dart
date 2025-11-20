import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:ui' as ui; //Pick color
// import 'dart:typed_data';
// import 'package:flutter/rendering.dart';
// import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'dart:math';
import 'package:charts_flutter/flutter.dart' as charts;
import 'package:google_fonts/google_fonts.dart';
// import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/services.dart';



void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: MainScreen(),
    );
  }
}

class MainScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(
        title: Text('Main Screen'),
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.blue,
              Colors.white,
            ],
          ),
        ),
        child: Column(
          children: [
            SizedBox(height: 20),
            Container(
              alignment: Alignment.center,
              child: Image.asset(
                'assets/images/logo.png',
                width: screenSize.height*0.3,
                height: screenSize.height*0.3,
              ),
            ),
            SizedBox(height: 10),
            Expanded(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    MenuOption(
                      label: "Let's Start",
                      icon: Icons.play_arrow,
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (BuildContext context) {
                        return AlertDialog(
                          title: Text("Please Select the way to titration in Normal or Realtime"),
                          actions: [
                              TextButton(
                              onPressed: () {
                                Navigator.of(context).pop();
                                Live_cam();
                              },
                              child: Text("Normal"),
                            ),
                            // The "Confirm" button
                              TextButton(
                              onPressed: () {
                                // Do something when the user confirms
                                Realtime();
                              },
                              child: Text("Realtime"),
                            ),
                          ],
                        );
                      },
                    );
                      },
                    ),
                    SizedBox(height: 20),
                    MenuOption(
                      label: "Tutorial",
                      icon: Icons.question_mark,
                      onTap: () {
                        Navigator.push(
                            context,
                            MaterialPageRoute(builder: (context) => Tutorial()), // เปลี่ยนเป็นหน้าอื่นที่ต้องการนำผู้ใช้ไป
                          );
                      },
                    ),
                    SizedBox(height: 20),
                    MenuOption(
                      label: "Calibrate",
                      icon: Icons.account_circle,
                      onTap: () {
                        Live_cam_Cali();
                      },
                    ),
                    SizedBox(height: 20),
                    MenuOption(
                      label: "Exit",
                      icon: Icons.exit_to_app,
                      onTap: () {
                        if (Platform.isAndroid) {
                          SystemNavigator.pop();
                        } else if (Platform.isIOS) {
                          exit(0);
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MenuOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const MenuOption({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 50,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: Colors.blue,
            ),
            SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                fontSize: 18,
                color: Colors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//_______________data___________________________
class DataPoint {
  final double pH; // ป้ายกำกับของจุด
  final double valueBase; // ค่าของจุด
  final charts.Color color; // สีของจุด
  final double diffpH;

  DataPoint(this.pH, this.valueBase, this.color, this.diffpH);
}
final List<DataPoint> data = [];
//---------------------------------------------
double eqi = 0.0;
double pKa = 0.0;
Future<void> Live_cam() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  final firstCamera = cameras.first;

  runApp(
    MaterialApp(
      theme: ThemeData.light(),
      home: CameraScreen(camera: firstCamera),
    ),
  );
}

class CameraScreen extends StatefulWidget {
  final CameraDescription camera;
  const CameraScreen({required this.camera});
  @override
  _CameraScreenState createState() => _CameraScreenState();
}

double PublicValueBase = 0.00;

class _CameraScreenState extends State<CameraScreen> {
  double Pos_X = 0.0,Pos_Y =0.0;
  final GlobalKey globalPositionFinder = GlobalKey();
  GlobalKey _globalKey = GlobalKey();
  // Update Text
  String textPH = "pH = ";
  String textStatement = "Next Value : ${PublicValueBase.toString()} mL";
  Color ColordotpH = Color.fromARGB(255, 168, 169, 171);
  void updateText(String Text) {
    setState(() {
      //text = "${Pos_X}, ${Pos_Y}";
      textPH = "${Text}";
      // print("${Text}");
    });
  }
  void updateText1(double Text) {
    setState(() {
      //text = "${Pos_X}, ${Pos_Y}";
      textStatement = "Next Value : ${Text.toStringAsFixed(2).toString()} mL";
      // print("${Text}");
    });
  }

  //Live cam
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.medium,
    );

    _initializeControllerFuture = _controller.initialize();
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // getPosition
  final GlobalKey _widgetKey = GlobalKey();
      void getPosition() {
      RenderBox? widgetBox = _widgetKey.currentContext?.findRenderObject() as RenderBox?;
      Offset widgetPosition = widgetBox?.localToGlobal(Offset.zero) ?? Offset.zero;
      Pos_X = widgetPosition.dx;
      Pos_Y = widgetPosition.dy;
      //print('Widget position: ${widgetPosition.dx}, ${widgetPosition.dy}');
  }
  // Collect color
void CollectpH() async {
    final imageBytes = await _controller.takePicture();
    final image = await loadImage(File(imageBytes.path));
    final rgbaBytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final pixels = rgbaBytes!.buffer.asUint8List();
    final pixelOffset = (image.width ~/ 2 + image.height ~/ 2 * image.width) * 4;// Each pixel consists of 4 bytes (R, G, B, A)
    final r = pixels[pixelOffset];
    final g = pixels[pixelOffset + 1];
    final b = pixels[pixelOffset + 2];
    //print('Captured color: RGB($r, $g, $b)');
    List<double> hsv = rgbToHsv(r, g, b);
    setState(() {
        ColordotpH = Color.fromARGB(255, r, g, b); // Set the new value to black
    });

    //print("Hue = ${hsv[0].toStringAsFixed(2)}");
    CheckpH(hsv[0], PublicValueBase);//Check+update text
    updateText1(PublicValueBase);
  }

Future<ui.Image> loadImage(File file) async {
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frameInfo = await codec.getNextFrame();
  return frameInfo.image;
  }
List<double> rgbToHsv(int red, int green, int blue) {
  double r = red / 255.0;
  double g = green / 255.0;
  double b = blue / 255.0;

  double mx = max(max(r, g), b);
  double mn = min(min(r, g), b);
  double hue, saturation, value;

  if (mx == mn) {
    hue = 0;
  } else if (mx == r) {
    hue = ((g - b) / (mx - mn)) % 6;
  } else if (mx == g) {
    hue = (b - r) / (mx - mn) + 2;
  } else {
    hue = (r - g) / (mx - mn) + 4;
  }
  hue *= 60;

  saturation = 0;
  value = mx;

  return [hue, saturation, value];
}
void CheckpH(double hue,double valueBase)
{
  if(hue<= 5 || hue >= 300)
  {
    return updateText("Invalid Input");
  }
  else if(hue < 9)
  {
    if(data.isNotEmpty)
      data.add(DataPoint(3.6 ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),3.6-data.last.pH));
    else
      data.add(DataPoint(3.6 ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),0));
    PublicValueBase+=0.05; // เมื่อกดเพิ่ม valueBase รวม
    return updateText("pH = <3.6");
  }
  else if(hue > 252.1)
  {
    if(data.isNotEmpty)
      data.add(DataPoint(10.4 ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),10.4-data.last.pH));
    else
      data.add(DataPoint(10.4 ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),0));
    PublicValueBase+=0.05; // เมื่อกดเพิ่ม valueBase รวม
    return updateText("pH = >10.4");
  }

  List<double> datapH = [9,10,12,14,16,24,29,33,45,48,52,57,59,64,72,85,99,112,150,159,166,175,179,183,184.8,190.6,193.2,206.3,217.3,228.3,238.3,244.2,248.8,250.7,252.1];
  for(int i=1; i< datapH.length;i++)
  {
    if(datapH[i] >= hue)
    {
      double pH_value = 3.6+(0.2*(i-1))+((hue-datapH[i-1])*0.2/(datapH[i]-datapH[i-1]));
      pH_value =((pH_value*10).round())/10.0;
      if(data.isNotEmpty)
        data.add(DataPoint(pH_value ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),pH_value-data.last.pH));
      else
        data.add(DataPoint(pH_value ,(valueBase*100).round()/100 , charts.ColorUtil.fromDartColor(Colors.blue),0));
      // print("${pH_value} ,${(valueBase*100).round()/100}");
      PublicValueBase+=0.05; // เมื่อกดเพิ่ม valueBase รวม
      return updateText("pH = " + pH_value.toString());
    }
  }
}
  void Undo()
  {
    if(!data.isEmpty)
    {
      data.removeLast();
      if(PublicValueBase!=0.00)
        PublicValueBase-= 0.05;
      updateText1(PublicValueBase);
    }
  }
  void Go_back()
  {
    showDialog(
      context: context,
      builder: (BuildContext context) {
    return AlertDialog(
      title: Text("Please Confirm to leave"),
      content: Text(" If you confirm you will lose your titration data"),
      actions: [
        // The "Cancel" button
        TextButton(
          onPressed: () {
            // Close the dialog
            Navigator.of(context).pop();
          },
          child: Text("Cancel"),
        ),
        // The "Confirm" button
        TextButton(
          onPressed: () {
            // Do something when the user confirms
            main();
            PublicValueBase = 0.0;
            while(!data.isEmpty)
              data.removeLast();
            // Close the dialog
            Navigator.of(context).pop();
          },
          child: Text("Confirm"),
        ),
      ],
    );
  },
);
  }
  void findEqi()
  {
    int level_highest=0;
    double diffpH_mx=0;
    for(int i=0;i<data.length;i++)
    {
      if(data[i].diffpH>=diffpH_mx)
      {
        diffpH_mx = data[i].diffpH;
        level_highest = i;
      }
    }
    eqi = data[level_highest].valueBase;
  }
  void findpKa()
  {
    double level_pKa = eqi/2.0;
    for(int i=1;i<data.length;i++)
    {
      if(level_pKa < data[i].valueBase)
      {
        pKa = data[i-1].pH + (((data[i].pH - data[i-1].pH)/(data[i].valueBase - data[i-1].valueBase))*(level_pKa-data[i-1].valueBase));
        //print("datapHi-1 = ${data[i-1].pH}, datapHi = ${data[i].pH} , data[i].valueBase = ${data[i].valueBase},data[i-1].valueBase = ${data[i-1].valueBase}");
        //print(data[i-1].pH + (((data[i].pH - data[i-1].pH)/(data[i].valueBase - data[i-1].valueBase))*(level_pKa-data[i-1].valueBase)));
        break;
      }
    }
  }
  void Select_Acid()
  {
    findEqi();
    findpKa();
    showDialog(
      context: context,
      builder: (BuildContext context) {
    return AlertDialog(
      title: Text("Please Select type of Acid"),
      actions: [
          TextButton(
          onPressed: () {
            StatementofAcid = 1;
            Navigator.of(context).pop();
            Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SimpleLineChart(series),
                          ),
                    );
          },
          child: Text("Strong acid"),
        ),
        // The "Confirm" button
          TextButton(
          onPressed: () {
            // Do something when the user confirms
            StatementofAcid = 2;
            Navigator.of(context).pop();
            Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SimpleLineChart(series),
                          ),
                    );
          },
          child: Text("Weak acid"),
        ),
      ],
    );
  },
);
  }
  //Interphase
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: const Text('Let\'s go to Titration')),
      body: RepaintBoundary(
        key: _globalKey,
        child : Column(
          children : [
            Stack(
                children: [
                  FutureBuilder<void>(
                  future: _initializeControllerFuture,
                  key: globalPositionFinder,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.done) {
                        return CameraPreview(_controller);
                    } else {
                        return Center(child: CircularProgressIndicator());
                }
              },
            ),
        Positioned.fill(
          child: Align(
            alignment: Alignment.center,
              child: Container(
              key: _widgetKey,
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
              ),
            ),
        ),
        ),
      ],
    ),
      Stack(
        children : [
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
              children : [
                Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: () {
                      //getPosition();
                      CollectpH();
                    },
                    child: Text('Collect pH'),
                  ),
                  SizedBox(width: 16),
                  ElevatedButton(
                    child: Text('Undo'),
                    onPressed: ()
                    {
                      Undo();
                    },
                  ),
                ],
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                        Icon(Icons.circle,color: ColordotpH,),
                        Text(textPH,style: TextStyle(fontSize: 18,color: Color.fromARGB(255, 35, 74, 106),fontWeight: FontWeight.bold),),

              ],),
                Text(textStatement,style: TextStyle(fontSize: 18,color: Color.fromARGB(255, 35, 74, 106),fontWeight: FontWeight.bold),),
              ],
              ),
              Container (
                child: Align (
                  alignment: Alignment.topLeft,
                  child: InkWell (
                    onTap: () {
                      // do something when the image is tapped
                      Go_back();
                    },
                      child: Icon(Icons.arrow_circle_left_outlined,
                      color: Color.fromARGB(255, 52, 160, 247),
                      size: 40,
                    ),
                  ),
                ),
              ),
              Visibility(
                child : Container (
                    child: Align (
                      alignment: Alignment.topRight,
                      child: InkWell (
                        onTap: () {
                          // do something when the image is tapped
                            Select_Acid();
                        },
                          child: Icon(Icons.arrow_circle_right_outlined,
                          color: Color.fromARGB(255, 52, 160, 247),
                          size: 40,
                        ),
                      ),
                    ),
                ),
                visible: PublicValueBase >= 1.20,
              ),
            ],
          ),
          ],
        ),
      ),
    );
  }
}

int StatementofAcid = 0;
List<charts.Series<DataPoint, num>> series = [
      charts.Series(
        id: 'Data',
        data: data,
        domainFn: (DataPoint series, _) => series.valueBase, // เลือกข้อมูลที่จะใช้เป็นแกน x
        measureFn: (DataPoint series, _) => series.pH, // เลือกข้อมูลที่จะใช้เป็นแกน y
        colorFn: (DataPoint series, _) => series.color) // เลือกข้อมูลที่จะใช้เป็นสี
        ..setAttribute(charts.pointSymbolRendererFnKey, (_, __) => charts.CircleSymbolRenderer()),
    ];
// สร้างคลาส SimpleLineChart เพื่อแสดงกราฟเส้น


int language = 1;

class SimpleLineChart extends StatefulWidget {
    final List<charts.Series> seriesList; // ข้อมูลที่จะใช้ในกราฟ
    SimpleLineChart(this.seriesList);

  @override
  _SimpleLineChartState createState() => _SimpleLineChartState();
}
Future<bool> _requestPermission() async {
    if (Platform.isAndroid || Platform.isIOS) {
      PermissionStatus status = await Permission.storage.request();
      return status.isGranted;
    }
    return false;
}

class _SimpleLineChartState extends State<SimpleLineChart> {
  String TextSummarize = " ";
  String textResult = "Result";
  @override
  void initState() {
    super.initState();
    UpdateTextSummarize(); // เรียกใช้ฟังก์ชันใน initState()
  }
  void UpdateTextSummarize()
  {

    setState(() {
    if(language == 1 && StatementofAcid == 1)
    {
      TextSummarize = "\t\t\t\tFrom the experimental graph, it was found that in the titration between \"strong acid\" and \"stong base\", the equivalence is $eqi mL which can indicate that \"strong acid\" and \"strong base\" react at $eqi mL.";
      textResult = "Result";
    }
    else if(language == 2 && StatementofAcid == 1)
    {
      TextSummarize = "\t\t\t\tจากกราฟการทดลองพบว่า ในการไทเทรตระหว่าง \"กรดแก่\" กับ \"เบสแก่\" จะมีค่าสมมูลอยู่ที่ $eqi mL ซึ่งสามารถบ่งบอกว่า \"กรดแก่\" กับ \"เบสแก่\" ทำปฏิกิริยากันหมดที่ $eqi mL";
      textResult = "ผลการทดลอง";
    }
    else if(language == 1 && StatementofAcid == 2)
    {
      TextSummarize = "\t\t\t\tFrom the experimental graph, it was found that in the titration between \"weak acid\" and \"stong base\", the equivalence is $eqi mL which can indicate that \"weak acid\" and \"strong base\" react at $eqi mL but for weak acid, a value of pKa is ${pKa.toStringAsFixed(1)} that is constant of weak acid.";
      textResult = "Result";
    }else if(language == 2 && StatementofAcid == 2)
    {
      TextSummarize = "\t\t\t\tจากกราฟการทดลองพบว่า ในการไทเทรตระหว่าง \"กรดอ่อน\" กับ \"เบสแก่\" จะมีค่าสมมูลอยู่ที่ $eqi mL ซึ่งสามารถบ่งบอกว่า \"กรดอ่อน\"กับ\"เบสแก่\"ทำปฏิกิริยากันหมดที่ $eqi mL แต่สำหรับกรดอ่อน จะมีค่า pKa คือ ${pKa.toStringAsFixed(1)} ซึ่งคือค่าคงที่ของกรดอ่อน";
      textResult = "ผลการทดลอง";
    }
    });
  }
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Result'),
      ),
      body: Stack(
        children : [
            Container(
                decoration: BoxDecoration(
                gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.blue,
                  Colors.white,
            ],
          ),
        ),
      ),
    // แปลงข้อมูลให้เป็นรูปแบบที่ charts_flutter เข้าใจได้
    Column(
      children: [
        //Table Card
        Container(
          padding: EdgeInsets.all(15),
          child : Card(
                child : Padding(
                  padding : EdgeInsets.all(15),
                    child : Column(
                      children : [
                        Text('Table show your Titration (-o-)',
                            style: GoogleFonts.prompt(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: Color.fromARGB(255, 40, 98, 207),
                          ),
                        ),
                        Text('Volumn of Base used : 0.00 - ${((PublicValueBase*100).round()/100.0).toStringAsFixed(2).toString()} mL',
                            style: GoogleFonts.prompt(
                            fontSize: 10,
                            fontWeight: FontWeight.w400,
                            color: Color.fromARGB(255, 40, 98, 207),
                          ),
                        ),
                    Padding(
                      padding: const EdgeInsets.all(5.0),
                      child : AspectRatio(
                        aspectRatio: 1,
                        child: LineChart(
                        LineChartData(
                        minX: 0.0, // Minimum value on the x-axis
                        maxX: 1.6, // Maximum value on the x-axis
                        minY: 0.0, // Minimum value on the y-axis (pH)
                        maxY: 14.0, // Maximum value on the y-axis (pH)
                        titlesData: FlTitlesData(
                              bottomTitles: SideTitles(
                                showTitles: true, // show the x axis titles
                                getTitles: (value) {
                                      return value.toStringAsFixed(2);
                                    },
                                interval: 0.2, // show a title every 0.2 units
                              ),
                              leftTitles: SideTitles(
                                showTitles: true, // show the y axis titles
                                getTitles: (value) {
                                      return value.toStringAsFixed(1);
                                    },
                                interval: 1, // show a title every 1 units
                              ),
                            ),
                        axisTitleData: FlAxisTitleData(
                              show: true,
                              // Set the bottom title to "X Axis"
                              bottomTitle: AxisTitle(
                                showTitle: true,
                                titleText: "Volumn of base (mL)",
                                textStyle: GoogleFonts.prompt(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Color.fromARGB(255, 40, 98, 207),
                                  ),
                                margin : -5.0,
                                reservedSize: 10,
                              ),
                              // Set the left title to "Y Axis"
                              leftTitle: AxisTitle(
                                showTitle: true,
                                titleText: "Value of pH",
                                textStyle: GoogleFonts.prompt(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                    color: Color.fromARGB(255, 40, 98, 207),
                                  ),
                                margin : 0.0,
                                reservedSize: 10,
                              ),
                        ),
                        borderData: FlBorderData(
                          show: true,
                          border: Border.all(color: Color.fromARGB(255, 8, 90, 255)),
                        ),
                        gridData: FlGridData(
                          show: true,
                          drawHorizontalLine: true,
                          drawVerticalLine: false,
                        ),

                        lineBarsData: [
                          LineChartBarData(
                            spots: data.map((dataPoint) {
                              return FlSpot(dataPoint.valueBase, dataPoint.pH);
                            }).toList(),
                            isCurved: true,
                            colors: [Color.fromARGB(255, 2, 116, 255)],
                            dotData: FlDotData(
                              show: false, // Set true to show dots on the chart
                            ),
                          ),
                        ],
                    ),
                  ),
                  ),
                ),
                  ]
                ),
                ),
              ),
          ),
          //End Table Card
          //Result Start
                SizedBox(
                  height: MediaQuery.of(context).size.height * 0.3,
                  child: Card(
                        child:  Padding(
                            padding: const EdgeInsets.all(15.0),
                            child : Column(
                              mainAxisAlignment: MainAxisAlignment.start,
                              children: [
                                Align(
                                  alignment: Alignment.topCenter,
                                  child : Text(textResult,
                                  style: GoogleFonts.prompt(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w600,
                                  color: Color.fromARGB(255, 40, 98, 207),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.vertical,
                                    child : Text(
                                      TextSummarize,
                                      style: GoogleFonts.prompt(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                      color: Color.fromARGB(255, 40, 98, 207),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ),
                ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                    InkWell (
                        onTap: () {
                            language = 1;
                            UpdateTextSummarize();
                        },
                        child : Container(
                            alignment: Alignment.bottomLeft,
                                child: Image.asset(
                                      'assets/images/flag_USA.png',
                                      width: 80,
                                      height: 40,
                                    ),
                          ),
                        ),
                    InkWell (
                        onTap: () {
                            language = 2;
                            UpdateTextSummarize();
                        },
                        child : Container(
                            alignment: Alignment.bottomLeft,
                                child: Image.asset(
                                      'assets/images/flag_Thai.png',
                                      width: 80,
                                      height: 40,
                                    ),
                          ),
                        ),
                      InkWell(
                          onTap: () => createAndSaveFile(),
                          child: Icon(Icons.download, color:Color.fromARGB(255, 40, 98, 207),)
                      ),
                      SizedBox(width : 10),
                      ElevatedButton(
                                  style: ButtonStyle(backgroundColor: MaterialStateProperty.all(Color.fromARGB(255, 123, 209, 255))) ,
                                  onPressed: () {
                                        Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => MyApp()), // เปลี่ยนเป็นหน้าอื่นที่ต้องการนำผู้ใช้ไป
                                      );
                                    },
                                  child: Text("Go to Main Menu"),
                                  ),
                    ],
                  ),
                ],
            ),
          ],
        ),
    );
  }

  Future<void> createAndSaveFile() async {
    // ตรวจสอบสิทธิ์ในการเข้าถึง External Storage
    if (await Permission.storage.request().isGranted) {
      // สร้างข้อมูลที่ต้องการบันทึกลงในไฟล์

      // อ่านพื้นที่ External Storage ที่ใช้เก็บข้อมูล
      Directory? directory = await getExternalStorageDirectory();
      if (directory != null) {
        File file = File('${directory.path}/data.txt');
        if (!file.existsSync()) {
          file.createSync();
        }

        // เขียนข้อมูลลงในไฟล์
        String content = '';
            for (int i=0;i<data.length;i++) {
              content += 'Base = ${(data[i].valueBase).toString()} --> pH = ${data[i].pH.toString()}\n';
            }
        await file.writeAsString(content);

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Success'),
            content: Text('File created and saved successfully.'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('OK'),
              ),
            ],
          ),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Error'),
            content: Text('Could not access external storage.'),
            actions: [
              ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text('OK'),
              ),
            ],
          ),
        );
      }
    } else {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Permission Denied'),
          content: Text('You must grant storage permission to create and save the file.'),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('OK'),
            ),
          ],
        ),
      );
    }
  }
}

class Tutorial extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
          textTheme : GoogleFonts.promptTextTheme(),
        ),
      home: Scaffold(
        appBar: AppBar(
          title: Text('Tutorial'),
        ),
        body: Stack(
          children: [
            Container(
                        decoration: BoxDecoration(
                        gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.blue,
                          Colors.white,
                        ],
                      ),
                    ),
                  ),
          SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(30.0),
                      child: Align(
                              alignment : Alignment.topCenter,
                      child : Column(
                        children : [
                          Text('Tutorial',style: GoogleFonts.prompt(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Color.fromARGB(255, 19, 57, 185),
                              ),
                            ),
                          Text("1. Calibrate by buffer pH 4.01, 7.01 and 10.01"),
                          Image.asset('assets/images/Tutorial/pH7_01.png',
                              width: 300,
                              height: 500,
                            ),
                          Text("Should be in enough White Light"),
                          Text("Repeat until the word changes \"Success\""),
                          Text("\n2. Click Next \"Let's Started\" "),
                          //img("..."),
                          Text("\n3. Let's started Titration"),
                          //img("..."),
                          Text("\n4. Let's red dot on Cuvette when you ready to collect, you click on the \"Collect\""),
                          //img("..."),
                          Text("And you click until there is next button on right side of screen"),
                          Text("\n5. You can continue to titrate it, but if you click \"Next\" you will enter result page"),
                          Text("\n6. Wait for Analyze and Tah-dah Titration curve!!! with result"),
                          Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                        Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => MyApp()), // เปลี่ยนเป็นหน้าอื่นที่ต้องการนำผู้ใช้ไป
                                      );
                                    },
                                  child: Text("Back"),
                                  ),
                                  SizedBox(
                                    width : 10,
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Live_cam();
                                    },
                                    child: Text("Let's go to Titrate"),
                                  ),
                                ],
                              ),
                        ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
    );
  }
}

class Credit extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(
          textTheme : GoogleFonts.promptTextTheme(),
        ),
      home: Scaffold(
        appBar: AppBar(
          title: Text('Credit'),
        ),
        body: Stack(
          children: [
            Container(
                        decoration: BoxDecoration(
                        gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.blue,
                          Colors.white,
                        ],
                      ),
                    ),
                  ),
          SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(30.0),
                      child: Align(
                              alignment : Alignment.topCenter,
                      child : Column(
                        children : [
                          Text('Credit',style: GoogleFonts.prompt(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: Color.fromARGB(255, 19, 57, 185),
                              ),
                            ),
                          Text("",),
                          //img("..."),
                          Text("Should be in enough White Light"),
                          Text("Repeat until the word changes \"Success\""),
                          Text("\n2. Click Next \"Let's Started\" "),
                          //img("..."),
                          Text("\n3. Let's started Titration"),
                          //img("..."),
                          Text("\n4. Let's red dot on Cuvette when you ready to collect, you click on the \"Collect\""),
                          //img("..."),
                          Text("And you click until there is next button on right side of screen"),
                          Text("\n5. You can continue to titrate it, but if you click \"Next\" you will enter result page"),
                          Text("\n6. Wait for Analyze and Tah-dah Titration curve!!! with result"),
                          Row(
                                children: [
                                  ElevatedButton(
                                    onPressed: () {
                                        Navigator.push(
                                        context,
                                        MaterialPageRoute(builder: (context) => MyApp()), // เปลี่ยนเป็นหน้าอื่นที่ต้องการนำผู้ใช้ไป
                                      );
                                    },
                                  child: Text("Back"),
                                  ),
                                  SizedBox(
                                    width : 10,
                                  ),
                                  ElevatedButton(
                                    onPressed: () {
                                      Live_cam();
                                    },
                                    child: Text("Let's go to Titrate"),
                                  ),
                                ],
                              ),
                        ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ),
    );
  }
}

Future<void> Live_cam_Cali() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  final firstCamera = cameras.first;

  runApp(
    MaterialApp(
      theme: ThemeData.light(),
      home: CameraScreen_Cali(camera: firstCamera),
    ),
  );
}

class CameraScreen_Cali extends StatefulWidget {
  final CameraDescription camera;
  const CameraScreen_Cali({required this.camera});
  @override
  _CameraScreenStateCali createState() => _CameraScreenStateCali();
}

class _CameraScreenStateCali extends State<CameraScreen_Cali> {
  double Pos_X = 0.0,Pos_Y =0.0;
  final GlobalKey globalPositionFinder = GlobalKey();
  GlobalKey _globalKey = GlobalKey();
  // Update Text
  String textbuffer = "Buffer pH: 4.01";
  String textStatus = " ";
  Color coText1= Color.fromARGB(255, 1, 168, 43);
  int cnt = 0;
  void updateText(String Text) {
    setState(() {
      textbuffer = "Buffer pH: ${Text}";
    });
  }
  void updateText1(String Text){
    setState(() {
      textStatus = "${Text}";
    });
  }
  //Live cam
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.medium,
    );

    _initializeControllerFuture = _controller.initialize();
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // getPosition
  final GlobalKey _widgetKey = GlobalKey();
      void getPosition() {
      RenderBox? widgetBox = _widgetKey.currentContext?.findRenderObject() as RenderBox?;
      Offset widgetPosition = widgetBox?.localToGlobal(Offset.zero) ?? Offset.zero;
      Pos_X = widgetPosition.dx;
      Pos_Y = widgetPosition.dy;
  }
  // Collect color
void CheckpH() async {
    final imageBytes = await _controller.takePicture();
    final image = await loadImage(File(imageBytes.path));
    final rgbaBytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final pixels = rgbaBytes!.buffer.asUint8List();
    final pixelOffset = (image.width ~/ 2 + image.height ~/ 2 * image.width) * 4;// Each pixel consists of 4 bytes (R, G, B, A)
    final r = pixels[pixelOffset];
    final g = pixels[pixelOffset + 1];
    final b = pixels[pixelOffset + 2];
    double pH_main = findpH(r, g, b);
    print("${pH_main}");
    if(((3.8<=pH_main && pH_main<=4.2) && cnt == 0))//pH 4.01
    {
      cnt++;
      coText1 = Color.fromARGB(255, 1, 168, 43);
      updateText1("All right, Correct!!!");
      updateText("7.01");
    }else if((6.8<=pH_main && pH_main<=7.2) && cnt == 1) // 7.01
    {
      cnt++;
      coText1 = Color.fromARGB(255, 1, 168, 43);
      updateText1("All right, Correct!!!");
      updateText("10.01");
    }else if((9.8<=pH_main && pH_main<=10.2) && cnt == 2)//10.01
    {
      cnt++;
      updateText1("All right, Correct!!!");
      coText1 = Color.fromARGB(255, 1, 168, 43);
      updateText1("Success");
    }else
    {
      updateText1("Ah, it's incorrect");
      coText1 = Color.fromARGB(255, 168, 1, 1);
    }

  }

Future<ui.Image> loadImage(File file) async {
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frameInfo = await codec.getNextFrame();
  return frameInfo.image;
}

double findpH(int red, int green, int blue) {
  double r = red / 255.0;
  double g = green / 255.0;
  double b = blue / 255.0;

  double mx = max(max(r, g), b);
  double mn = min(min(r, g), b);
  double hue;

  if (mx == mn) {
    hue = 0;
  } else if (mx == r) {
    hue = ((g - b) / (mx - mn)) % 6;
  } else if (mx == g) {
    hue = (b - r) / (mx - mn) + 2;
  } else {
    hue = (r - g) / (mx - mn) + 4;
  }
  hue *= 60;
  List<double> datapH = [9,10,12,14,16,24,29,33,45,48,52,57,59,64,72,85,99,112,150,159,166,175,179,183,184.8,190.6,193.2,206.3,217.3,228.3,238.3,244.2,248.8,250.7,252.1];
    for(int i=1; i< datapH.length;i++)
    {
      if(datapH[i] >= hue)
      {
        double pH_value = 3.6+(0.2*(i-1))+((hue-datapH[i-1])*0.2/(datapH[i]-datapH[i-1]));
        pH_value =((pH_value*10).round())/10.0;
        return pH_value;
      }
    }
    return 0;
  }

  //Interphase
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: const Text('Let\'s go to Calibration')),
      body: RepaintBoundary(
        key: _globalKey,
        child : Column(
          children : [
            Stack(
                children: [
            FutureBuilder<void>(
              future: _initializeControllerFuture,
              key: globalPositionFinder,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                    return CameraPreview(_controller);
                } else {
                    return Center(child: CircularProgressIndicator());
            }
          },
        ),
        Positioned.fill(
          child: Align(
            alignment: Alignment.center,
              child: Container(
              key: _widgetKey,
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
              ),
            ),
          ),
        ),
      ],
    ),
      Stack(
        children : [
          Column(
            children : [
                ElevatedButton(
                  onPressed: () {
                    CheckpH();
                  },
                  child: Text('Calibrate'),
                ),
                SizedBox(height: 5),
                Text(textbuffer,style: TextStyle(fontSize: 18,color: Color.fromARGB(255, 35, 74, 106),fontWeight: FontWeight.bold),),
                Text(textStatus,style: TextStyle(fontSize: 18,color: coText1 ,fontWeight: FontWeight.bold),),
                if (cnt == 3) // use if statement for visibility
                Align (
                  alignment: Alignment.topRight,
                  child: InkWell (
                    onTap: () {
                      // do something when the image is tapped
                        main();
                    },
                      child: Icon(Icons.arrow_circle_right_outlined,
                      color: Color.fromARGB(255, 52, 160, 247),
                      size: 40,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ),
);
}

}


Future<void> Realtime() async {
  WidgetsFlutterBinding.ensureInitialized();
  final cameras = await availableCameras();
  final firstCamera = cameras.first;

  runApp(
    MaterialApp(
      theme: ThemeData.light(),
      home: CameraScreen_Realtime(camera: firstCamera),
    ),
  );
}

class CameraScreen_Realtime extends StatefulWidget {
  final CameraDescription camera;
  const CameraScreen_Realtime({required this.camera});
  @override
  _CameraScreenStateRealtime createState() => _CameraScreenStateRealtime();
}

class _CameraScreenStateRealtime extends State<CameraScreen_Realtime> {
  double Pos_X = 0.0,Pos_Y =0.0;
  int State = 0;
  final GlobalKey globalPositionFinder = GlobalKey();
  GlobalKey _globalKey = GlobalKey();
  // Update Text
  String textStatus = "pH: -";
  Color coText1= Color.fromARGB(255, 1, 168, 43);
  int cnt = 0;
  void updateText(String Text) {
    setState(() {
      textStatus = "pH: ${Text}";
    });
  }
  //Live cam
  late CameraController _controller;
  late Future<void> _initializeControllerFuture;
  @override
  void initState() {
    super.initState();
    _controller = CameraController(
      widget.camera,
      ResolutionPreset.medium,
    );

    _initializeControllerFuture = _controller.initialize();
  }
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // getPosition
  final GlobalKey _widgetKey = GlobalKey();
      void getPosition() {
      RenderBox? widgetBox = _widgetKey.currentContext?.findRenderObject() as RenderBox?;
      Offset widgetPosition = widgetBox?.localToGlobal(Offset.zero) ?? Offset.zero;
      Pos_X = widgetPosition.dx;
      Pos_Y = widgetPosition.dy;
  }
  // Collect color
void CheckpH() async {
    final imageBytes = await _controller.takePicture();
    final image = await loadImage(File(imageBytes.path));
    final rgbaBytes = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    final pixels = rgbaBytes!.buffer.asUint8List();
    final pixelOffset = (image.width ~/ 2 + image.height ~/ 2 * image.width) * 4;// Each pixel consists of 4 bytes (R, G, B, A)
    final r = pixels[pixelOffset];
    final g = pixels[pixelOffset + 1];
    final b = pixels[pixelOffset + 2];
    double pH_main = findpH(r, g, b);
    updateText("${pH_main}");
    //print("${pH_main}");
  }

Future<ui.Image> loadImage(File file) async {
  final bytes = await file.readAsBytes();
  final codec = await ui.instantiateImageCodec(bytes);
  final frameInfo = await codec.getNextFrame();
  return frameInfo.image;
}

void Go_back()
  {
    showDialog(
      context: context,
      builder: (BuildContext context) {
    return AlertDialog(
      title: Text("Please Confirm to leave"),
      actions: [
        // The "Cancel" button
        TextButton(
          onPressed: () {
            // Close the dialog
            Navigator.of(context).pop();
          },
          child: Text("Cancel"),
        ),
        // The "Confirm" button
        TextButton(
          onPressed: () {
            // Do something when the user confirms
            main();
            PublicValueBase = 0.0;
            while(!data.isEmpty)
              data.removeLast();
            // Close the dialog
            Navigator.of(context).pop();
          },
          child: Text("Confirm"),
        ),
      ],
    );
  },
);
  }
double findpH(int red, int green, int blue) {
  double r = red / 255.0;
  double g = green / 255.0;
  double b = blue / 255.0;

  double mx = max(max(r, g), b);
  double mn = min(min(r, g), b);
  double hue;

  if (mx == mn) {
    hue = 0;
  } else if (mx == r) {
    hue = ((g - b) / (mx - mn)) % 6;
  } else if (mx == g) {
    hue = (b - r) / (mx - mn) + 2;
  } else {
    hue = (r - g) / (mx - mn) + 4;
  }
  hue *= 60;
  List<double> datapH = [9,10,12,14,16,24,29,33,45,48,52,57,59,64,72,85,99,112,150,159,166,175,179,183,184.8,190.6,193.2,206.3,217.3,228.3,238.3,244.2,248.8,250.7,252.1];
    for(int i=1; i< datapH.length;i++)
    {
      if(datapH[i] >= hue)
      {
        double pH_value = 3.6+(0.2*(i-1))+((hue-datapH[i-1])*0.2/(datapH[i]-datapH[i-1]));
        pH_value =((pH_value*10).round())/10.0;
        return pH_value;
      }
    }
    return 0;
  }

  //Interphase
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;
    return Scaffold(
      appBar: AppBar(title: const Text('Let\'s go to Calibration in Realtime')),
      body: RepaintBoundary(
        key: _globalKey,
        child : Column(
          children : [
            Stack(
                children: [
            FutureBuilder<void>(
              future: _initializeControllerFuture,
              key: globalPositionFinder,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                    return CameraPreview(_controller);
                } else {
                    return Center(child: CircularProgressIndicator());
            }
          },
        ),
        Positioned.fill(
          child: Align(
            alignment: Alignment.center,
              child: Container(
              key: _widgetKey,
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.red,
              ),
            ),
          ),
        ),
      ],
    ),
      Stack(
        children : [
          Column(
            children : [
                Container (
                child: Align (
                  alignment: Alignment.topLeft,
                  child: InkWell (
                    onTap: () {
                      // do something when the image is tapped
                      Go_back();
                    },
                      child: Icon(Icons.arrow_circle_left_outlined,
                      color: Color.fromARGB(255, 52, 160, 247),
                      size: 40,
                    ),
                  ),
                ),
              ),
                Container (
                    child: Align (
                      alignment: Alignment.center,
                      child:
                        ElevatedButton(
                          onPressed: (){
                            CheckpH();
                            //print("${State}");
                          },
                          child: Text("Check pH",style: TextStyle(fontSize: 20,)
                        )
                    ),
                  ),
                ),
                Container(
                    child: Align (
                      alignment: Alignment.center,
                      child:
                        Text(textStatus,style: TextStyle(fontSize: 20,color: Color.fromARGB(255, 35, 74, 106),fontWeight: FontWeight.bold),),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ),
);
}

}