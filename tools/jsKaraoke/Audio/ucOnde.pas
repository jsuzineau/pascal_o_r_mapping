unit ucOnde;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2026 Jean SUZINEAU - MARS42                                       |
                                                                                |
    This program is free software: you can redistribute it and/or modify        |
    it under the terms of the GNU Lesser General Public License as published by |
    the Free Software Foundation, either version 3 of the License, or           |
    (at your option) any later version.                                         |
                                                                                |
    This program is distributed in the hope that it will be useful,             |
    but WITHOUT ANY WARRANTY; without even the implied warranty of              |
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the               |
    GNU Lesser General Public License for more details.                         |
                                                                                |
    You should have received a copy of the GNU Lesser General Public License    |
    along with this program.  If not, see <http://www.gnu.org/licenses/>.       |
                                                                                |
|                                                                               }

{$mode objfpc}{$H+}

//Affichage de la forme d'onde avec les ticks des timings.
//  molette        : défilement horizontal
//  Ctrl + molette : zoom autour de la souris
//  clic           : place le curseur de lecture (OnClic)
//  glisser un tick: déplace le tick (OnTick_Deplace au relâchement)
//Les temps sont en secondes ; TblTiming.t est un TDateTime.

interface

uses
    uBatpro_StringList,
    ublTiming,
    uOnde,
 Classes, SysUtils, Controls, Graphics, LCLType;

type
 TcOnde_Clic_Event= procedure( _t: Double) of object;
 TcOnde_Tick_Event= procedure( _bl: TblTiming; _t: Double) of object;

 { TcOnde }

 TcOnde
 =
  class( TCustomControl)
  //Gestion du cycle de vie
  public
    constructor Create( _Owner: TComponent); override;
  //Données (non possédées)
  public
    Onde: TOnde;
    slTiming: TBatpro_StringList;
    blSelection: TblTiming;
    function Duree: Double;
  //Vue
  private
    FDebut: Double;   //secondes au bord gauche
    FEchelle: Double; //secondes par pixel
    procedure SetDebut  ( _Value: Double);
    procedure SetEchelle( _Value: Double);
  public
    OnVue_Change: TNotifyEvent;
    property Debut  : Double read FDebut   write SetDebut;
    property Echelle: Double read FEchelle write SetEchelle;
    function x_from_t( _t: Double): Integer;
    function t_from_x( _x: Integer): Double;
    procedure Centre( _t: Double);
    procedure Zoom( _Facteur: Double; _x: Integer);
  //Curseur de lecture
  private
    FCurseur: Double;
    procedure SetCurseur( _Value: Double);
  public
    property Curseur: Double read FCurseur write SetCurseur;
    procedure Suit_Curseur;
  //Dessin
  protected
    procedure Paint; override;
  private
    procedure Dessine_Onde;
    procedure Dessine_Ticks;
    procedure Dessine_Tick( _bl: TblTiming; _t: Double);
    procedure Dessine_Curseur;
  //Souris
  private
    blDeplace: TblTiming;
    tDeplace: Double;
    function bl_from_x( _x: Integer): TblTiming;
  protected
    procedure MouseDown( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer); override;
    procedure MouseMove( _Shift: TShiftState; _X, _Y: Integer); override;
    procedure MouseUp  ( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer); override;
    function DoMouseWheel( _Shift: TShiftState; _WheelDelta: Integer; _MousePos: TPoint): Boolean; override;
  public
    OnClic: TcOnde_Clic_Event;
    OnTick_Deplace: TcOnde_Tick_Event;
  end;

implementation

const
     Tolerance_tick= 4; //pixels

{ TcOnde }

constructor TcOnde.Create( _Owner: TComponent);
begin
     inherited Create( _Owner);
     DoubleBuffered:= True;
     Color:= clBlack;
     Onde:= nil;
     slTiming:= nil;
     blSelection:= nil;
     FDebut:= 0;
     FEchelle:= 0.01;
     FCurseur:= 0;
     blDeplace:= nil;
     OnVue_Change  := nil;
     OnClic        := nil;
     OnTick_Deplace:= nil;
end;

function TcOnde.Duree: Double;
begin
     if Assigned( Onde)
     then
         Result:= Onde.Duree
     else
         Result:= 0;
end;

procedure TcOnde.SetDebut( _Value: Double);
begin
     if _Value > Duree - ClientWidth*FEchelle
     then
         _Value:= Duree - ClientWidth*FEchelle;
     if _Value < 0
     then
         _Value:= 0;
     if FDebut = _Value
     then
         exit;
     FDebut:= _Value;
     Invalidate;
     if Assigned( OnVue_Change)
     then
         OnVue_Change( Self);
end;

procedure TcOnde.SetEchelle( _Value: Double);
begin
     if _Value < 0.0005
     then
         _Value:= 0.0005;
     if _Value > 10
     then
         _Value:= 10;
     FEchelle:= _Value;
     Invalidate;
     SetDebut( FDebut);
     if Assigned( OnVue_Change)
     then
         OnVue_Change( Self);
end;

function TcOnde.x_from_t( _t: Double): Integer;
begin
     Result:= Round( (_t - FDebut) / FEchelle);
end;

function TcOnde.t_from_x( _x: Integer): Double;
begin
     Result:= FDebut + _x * FEchelle;
end;

procedure TcOnde.Centre( _t: Double);
begin
     Debut:= _t - (ClientWidth div 2) * FEchelle;
end;

procedure TcOnde.Zoom( _Facteur: Double; _x: Integer);
var
   t: Double;
begin
     t:= t_from_x( _x);
     Echelle:= FEchelle * _Facteur;
     Debut:= t - _x * FEchelle;
end;

procedure TcOnde.SetCurseur( _Value: Double);
begin
     if FCurseur = _Value
     then
         exit;
     FCurseur:= _Value;
     Invalidate;
end;

procedure TcOnde.Suit_Curseur;
var
   x: Integer;
begin
     x:= x_from_t( FCurseur);
     if (x < 0) or (x > ClientWidth - ClientWidth div 10)
     then
         Debut:= FCurseur - (ClientWidth div 10) * FEchelle;
end;

procedure TcOnde.Dessine_Onde;
var
   x, Milieu, h: Integer;
begin
     if nil = Onde
     then
         exit;
     Milieu:= ClientHeight div 2;
     Canvas.Pen.Color:= clLime;
     for x:= 0 to ClientWidth-1
     do
       begin
       h:= Round( Onde.Niveau_Max( t_from_x( x), t_from_x( x+1)) * Milieu);
       Canvas.Line( x, Milieu - h, x, Milieu + h + 1);
       end;
end;

procedure TcOnde.Dessine_Tick( _bl: TblTiming; _t: Double);
var
   x: Integer;
begin
     x:= x_from_t( _t);
     if (x < -50) or (x > ClientWidth)
     then
         exit;
     if _bl = blSelection
     then
         Canvas.Pen.Color:= clYellow
     else
         Canvas.Pen.Color:= clRed;
     Canvas.Line( x, 0, x, ClientHeight);
     Canvas.Font.Color:= Canvas.Pen.Color;
     Canvas.TextOut( x+2, 2, IntToStr( _bl.Texte_id));
end;

procedure TcOnde.Dessine_Ticks;
var
   i: Integer;
   bl: TblTiming;
begin
     if nil = slTiming
     then
         exit;
     Canvas.Brush.Style:= bsClear;
     for i:= 0 to slTiming.Count-1
     do
       begin
       bl:= blTiming_from_sl( slTiming, i);
       if nil = bl
       then
           continue;
       if bl = blDeplace
       then
           Dessine_Tick( bl, tDeplace)
       else
           Dessine_Tick( bl, bl.t * SecsPerDay);
       end;
end;

procedure TcOnde.Dessine_Curseur;
var
   x: Integer;
begin
     x:= x_from_t( FCurseur);
     Canvas.Pen.Color:= clAqua;
     Canvas.Line( x, 0, x, ClientHeight);
end;

procedure TcOnde.Paint;
begin
     Canvas.Brush.Style:= bsSolid;
     Canvas.Brush.Color:= Color;
     Canvas.FillRect( ClientRect);
     Dessine_Onde;
     Dessine_Ticks;
     Dessine_Curseur;
end;

function TcOnde.bl_from_x( _x: Integer): TblTiming;
var
   i: Integer;
   bl: TblTiming;
begin
     Result:= nil;
     if nil = slTiming
     then
         exit;
     for i:= 0 to slTiming.Count-1
     do
       begin
       bl:= blTiming_from_sl( slTiming, i);
       if     Assigned( bl)
          and (Abs( x_from_t( bl.t * SecsPerDay) - _x) <= Tolerance_tick)
       then
           exit( bl);
       end;
end;

procedure TcOnde.MouseDown( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer);
begin
     inherited MouseDown( _Button, _Shift, _X, _Y);
     SetFocus;
     if mbLeft <> _Button
     then
         exit;
     blDeplace:= bl_from_x( _X);
     if Assigned( blDeplace)
     then
         begin
         blSelection:= blDeplace;
         tDeplace:= blDeplace.t * SecsPerDay;
         Invalidate;
         end
     else if Assigned( OnClic)
     then
         OnClic( t_from_x( _X));
end;

procedure TcOnde.MouseMove( _Shift: TShiftState; _X, _Y: Integer);
begin
     inherited MouseMove( _Shift, _X, _Y);
     if Assigned( blDeplace)
     then
         begin
         tDeplace:= t_from_x( _X);
         Invalidate;
         end
     else if Assigned( bl_from_x( _X))
     then
         Cursor:= crSizeWE
     else
         Cursor:= crDefault;
end;

procedure TcOnde.MouseUp( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer);
var
   bl: TblTiming;
begin
     inherited MouseUp( _Button, _Shift, _X, _Y);
     if nil = blDeplace
     then
         exit;
     bl:= blDeplace;
     blDeplace:= nil;
     if Assigned( OnTick_Deplace) and (bl.t * SecsPerDay <> tDeplace)
     then
         OnTick_Deplace( bl, tDeplace);
     Invalidate;
end;

function TcOnde.DoMouseWheel( _Shift: TShiftState; _WheelDelta: Integer; _MousePos: TPoint): Boolean;
begin
     Result:= True;
     if ssCtrl in _Shift
     then
         begin
         if _WheelDelta > 0
         then
             Zoom( 1/1.25, _MousePos.X)
         else
             Zoom( 1.25, _MousePos.X);
         end
     else
         Debut:= FDebut - (_WheelDelta / 120) * 50 * FEchelle;
end;

end.
