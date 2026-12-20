import 'package:flutter/material.dart';

const ink = Color(0xff123e37),
    green = Color(0xff00745b),
    mint = Color(0xffc9f5da),
    muted = Color(0xff596e68),
    paper = Color(0xfff6f7f2),
    gold = Color(0xffffcb65);
TextStyle type(
  double size, [
  Color color = ink,
  FontWeight weight = FontWeight.w600,
]) => TextStyle(
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: size > 22 ? -1 : 0,
);
const gap = SizedBox(height: 16);
