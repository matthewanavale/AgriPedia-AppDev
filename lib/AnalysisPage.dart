import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'CropData.dart';
import 'CropManager.dart';
import 'CropFormPage.dart';
import 'Dashboard.dart';
import 'widgets/crop_cards.dart';
import 'package:logger/logger.dart';

class Analysis extends StatefulWidget {
  const Analysis({Key? key}) : super(key: key);

  @override
  State<Analysis> createState() => AnalysisState();
}

class AnalysisState extends State<Analysis> {
  var logger = Logger();

  Future<void> _saveCrops(CropDataManager cropDataManager) async {
    await cropDataManager.saveCrops();
  }

  @override
  Widget build(BuildContext context) {
    final cropDataManager = context.watch<CropDataManager>(); // Access CropDataManager from context
    final crops = cropDataManager.getCropList();
    Size screenSize = MediaQuery.of(context).size;

    logger.d(screenSize.height);

    return Scaffold(
      backgroundColor: const Color.fromRGBO(246, 245, 245, 1),
      appBar: AppBar(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SvgPicture.asset(
              'assets/Logo-appbar.svg',
              height: 30,
            ),
            const SizedBox(width: 8),
          ],
        ),
        centerTitle: false,
        automaticallyImplyLeading: false,
        backgroundColor: const Color.fromRGBO(246, 245, 245, 1),
      ),
      body: SingleChildScrollView(
        scrollDirection: Axis.vertical,
        child: Column(
          children: [
            Align(
              alignment: const Alignment(-0.8, 0.0),
              child: Text(
                'Live Analysis',
                style: TextStyle(
                  color: const Color.fromRGBO(38, 50, 56, 1),
                  fontWeight: FontWeight.w900,
                  fontFamily: 'Inter',
                  fontSize: 25,
                ),
                textAlign: TextAlign.left,
              ),
            ),
            Container(
              child: crops.isEmpty
                  ? Column(
                children: [
                  SizedBox(height: screenSize.height / 3),
                  Center(
                    child: SizedBox(
                      width: 260,
                      child: Text(
                        'Connect to hardware using Add Crop button from Home page',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 18,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ],
              )
                  : Column(
                children: [
                  Center(
                    child: Column(
                      children: crops.map((crop) {
                        return Column(
                          children: [
                            const Padding(padding: EdgeInsets.all(5.0)),
                            CropList(crop, cropDataManager),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget CropList(CropData crop, CropDataManager cropDataManager) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 10),
      padding: const EdgeInsets.only(left: 16, right: 4),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(0, 105, 46, 1),
        borderRadius: BorderRadius.circular(20.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            spreadRadius: 1,
            blurRadius: 3,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      constraints: const BoxConstraints(maxWidth: 365, minHeight: 90),
      child: Row(
        children: [
          const LeafIcon(),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: () {
                String scannedID = crop.devID;
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Dashboard(id: scannedID)),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      crop.name == '' ? crop.devID : crop.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color.fromRGBO(220, 253, 146, 1),
                        fontWeight: FontWeight.w900,
                        fontFamily: 'Inter',
                        fontSize: 16,
                      ),
                    ),
                    Text(
                      'Planted Date: ${crop.plantedDate}',
                      style: const TextStyle(
                        color: Color.fromRGBO(220, 253, 146, 1),
                        fontWeight: FontWeight.w400,
                        fontFamily: 'Lato',
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Edit crop',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => CropFormPage.edit(crop: crop),
              ),
            ),
            icon: SvgPicture.asset(
              'assets/Analysis-edit.svg',
              width: 16,
              height: 16,
            ),
          ),
          IconButton(
            tooltip: 'Delete crop',
            onPressed: () => showDialog(
              context: context,
              builder: (context) => Popuptrash(crop.devID, cropDataManager),
            ),
            icon: SvgPicture.asset(
              'assets/Analysis-trash.svg',
              width: 16,
              height: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget Popuptrash(String id, CropDataManager cropDataManager) {
    return AlertDialog(
      title: Text('Delete Confirmation'),
      content: Text('Are you sure you want to delete this item?'),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            setState(() {
              cropDataManager.removeCrop(id);
              _saveCrops(cropDataManager);
            });
            Navigator.of(context).pop(); // Close the dialog and return true
          },
          child: Text('Yes'),
        ),
        TextButton(
          onPressed: () {
            Navigator.of(context).pop(); // Close the dialog and return false
          },
          child: Text('No'),
        ),
      ],
    );
  }
}
