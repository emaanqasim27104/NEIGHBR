import 'package:flutter/material.dart';

class Skyline extends CustomPainter {
  const Skyline();
  @override
  void paint(Canvas c, Size size) {
    c.translate(size.width-300,size.height-144);
    final p=Paint();
    void box(double x,double y,double w,double h,int color) =>
      c.drawRect(Rect.fromLTWH(x,y,w,h),p..color=Color(color));
    c.drawCircle(const Offset(205,65),48,p..color=const Color(0xffffcc80));
    for(int i=0;i<9;i++){
      final x=40+i*32.0;
      final y=60+(i*29%52).toDouble();
      box(x,y,30,144-y,0xff8584ee);
      for(int j=0;j<3;j++) box(x+6,y+8+j*10,18,3,0xffb6b3ff);
    }
    for(int i=0;i<4;i++){
      final x=10+i*80.0,y=i.isEven?99.0:80.0;
      box(x,y,72,144-y,i.isEven?0xffffad86:0xffffefd3);
      c.drawPath(Path()..moveTo(x-5,y)..lineTo(x+36,y-31)..lineTo(x+77,y)..close(),p..color=const Color(0xff22204f));
      box(x+30,118,14,26,0xff39367b);
      for(final dx in [9,51]) box(x+dx,y+10,12,15,0xff544edc);
      c.drawOval(Rect.fromCenter(center:Offset(x,111),width:28,height:54),p..color=const Color(0xff86e4bb));
      box(x-1,108,3,36,0xff212451);
    }
  }
  @override
  bool shouldRepaint(Skyline oldDelegate)=>false;
}
