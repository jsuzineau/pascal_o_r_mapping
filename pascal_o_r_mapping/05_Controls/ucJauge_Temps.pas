unit ucJauge_Temps;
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

//Jauge horizontale représentant toute la durée, graduée en minutes.
//  clic, glisser: se déplace à cet endroit (OnDeplace)
//  molette      : se déplace de 5 secondes (OnDeplace)
//  taquets      : repères nommés, leur titre s'affiche au survol (si ShowHint)
//Dessinée par nos soins : même hauteur et même comportement
//sous Windows et sous Linux.

interface

uses
 Classes, SysUtils, Types, Controls, Forms, Graphics, LCLType, LMessages, Math;

type
 TcJauge_Temps_Event= procedure( _t: TDateTime) of object;

 TcJauge_Temps_Taquet
 =
  record
    t    : TDateTime;
    Titre: String;
  end;

 { TcJauge_Temps }

 TcJauge_Temps
 =
  class( TCustomControl)
  //Gestion du cycle de vie
  public
    constructor Create( _Owner: TComponent); override;
  protected
    class function GetControlClassDefaultSize: TSize; override;
  //Temps
  private
    FDuree   : TDateTime;
    FPosition: TDateTime;
    procedure SetDuree   ( _Value: TDateTime);
    procedure SetPosition( _Value: TDateTime);
    function x_from_t( _t: TDateTime): Integer;
    function t_from_x( _x: Integer): TDateTime;
  published
    property Duree   : TDateTime read FDuree    write SetDuree;
    property Position: TDateTime read FPosition write SetPosition;
  //Taquets: à ajouter par temps croissant
  private
    FTaquets: array of TcJauge_Temps_Taquet;
    function iTaquet_from_x( _x: Integer): Integer; //-1 avant le premier
    function Rect_from_iTaquet( _i: Integer): TRect;
  protected
    procedure CMHintShow( var _Message: TCMHintShow); message CM_HINTSHOW;
  public
    procedure Taquets_Vide;
    procedure Taquets_Ajoute( _t: TDateTime; _Titre: String);
  //Dessin
  protected
    procedure Paint; override;
  private
    procedure Dessine_Fond;
    procedure Dessine_Graduations;
    procedure Dessine_Taquets;
    procedure Dessine_Curseur;
    function  Minutes_par_graduation: Integer;
  //Souris
  private
    FGlisse: Boolean;
    procedure Deplace( _t: TDateTime);
  protected
    procedure MouseDown( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer); override;
    procedure MouseMove( _Shift: TShiftState; _X, _Y: Integer); override;
    procedure MouseUp  ( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer); override;
    function DoMouseWheel( _Shift: TShiftState; _WheelDelta: Integer; _MousePos: TPoint): Boolean; override;
  public
    property Glisse: Boolean read FGlisse; //bouton de souris enfoncé
  //Déplacement demandé: pendant le glisser et au relâchement
  private
    FOnDeplace: TcJauge_Temps_Event;
  published
    property OnDeplace: TcJauge_Temps_Event read FOnDeplace write FOnDeplace;
  //Propriétés héritées
  published
    property Align;
    property Anchors;
    property BorderSpacing;
    property Constraints;
    property Enabled;
    property Font;
    property Hint;
    property ParentFont;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property TabOrder;
    property Visible;
  end;

procedure Register;

implementation

const
     Molette_secondes= 5;
     Taquet_Couleur  = $00208020; //vert foncé

procedure Register;
begin
     RegisterComponents( 'Batpro', [TcJauge_Temps]);
end;

{ TcJauge_Temps }

constructor TcJauge_Temps.Create( _Owner: TComponent);
begin
     inherited Create( _Owner);
     DoubleBuffered:= True;
     Cursor:= crHandPoint;
     FDuree   := 0;
     FPosition:= 0;
     FTaquets:= nil;
     FGlisse:= False;
     FOnDeplace:= nil;
     with GetControlClassDefaultSize
     do
       SetInitialBounds( 0, 0, cx, cy);
end;

class function TcJauge_Temps.GetControlClassDefaultSize: TSize;
begin
     Result.cx:= 300;
     Result.cy:= 30;
end;

procedure TcJauge_Temps.SetDuree( _Value: TDateTime);
begin
     if FDuree = _Value
     then
         exit;
     FDuree:= _Value;
     Invalidate;
end;

procedure TcJauge_Temps.SetPosition( _Value: TDateTime);
var
   x: Integer;
begin
     if FPosition = _Value
     then
         exit;
     x:= x_from_t( FPosition);
     FPosition:= _Value;
     if x <> x_from_t( FPosition)
     then
         Invalidate;
end;

function TcJauge_Temps.x_from_t( _t: TDateTime): Integer;
begin
     Result:= 0;
     if FDuree <= 0
     then
         exit;
     Result:= Round( EnsureRange( _t / FDuree, 0, 1) * (ClientWidth-1));
end;

function TcJauge_Temps.t_from_x( _x: Integer): TDateTime;
begin
     Result:= 0;
     if ClientWidth <= 1
     then
         exit;
     Result:= EnsureRange( _x / (ClientWidth-1), 0, 1) * FDuree;
end;

procedure TcJauge_Temps.Taquets_Vide;
begin
     FTaquets:= nil;
     Invalidate;
end;

procedure TcJauge_Temps.Taquets_Ajoute( _t: TDateTime; _Titre: String);
var
   i: Integer;
begin
     i:= Length( FTaquets);
     SetLength( FTaquets, i+1);
     FTaquets[i].t    := _t;
     FTaquets[i].Titre:= _Titre;
     Invalidate;
end;

function TcJauge_Temps.iTaquet_from_x( _x: Integer): Integer;
var
   i: Integer;
begin
     Result:= -1;
     for i:= Low( FTaquets) to High( FTaquets)
     do
       if x_from_t( FTaquets[i].t) <= _x
       then
           Result:= i;
end;

//zone de la jauge comprise entre un taquet et le suivant
function TcJauge_Temps.Rect_from_iTaquet( _i: Integer): TRect;
begin
     Result:= ClientRect;
     Result.Left:= x_from_t( FTaquets[_i].t);
     if _i < High( FTaquets)
     then
         Result.Right:= x_from_t( FTaquets[_i+1].t);
end;

procedure TcJauge_Temps.CMHintShow( var _Message: TCMHintShow);
var
   i: Integer;
begin
     inherited;
     i:= iTaquet_from_x( _Message.HintInfo^.CursorPos.x);
     if i < 0
     then
         exit;
     _Message.HintInfo^.HintStr:=  FormatDateTime( 'hh:nn:ss', FTaquets[i].t)
                                  +'  '+FTaquets[i].Titre;
     //hors de cette zone, la LCL redemande la bulle
     _Message.HintInfo^.CursorRect:= Rect_from_iTaquet( i);
end;

procedure TcJauge_Temps.Dessine_Fond;
begin
     Canvas.Brush.Style:= bsSolid;
     Canvas.Brush.Color:= clWhite;
     Canvas.FillRect( ClientRect);
     Canvas.Brush.Color:= $00F0D0A0; //bleu clair : partie écoulée
     Canvas.FillRect( 0, 0, x_from_t( FPosition), ClientHeight);
     Canvas.Brush.Style:= bsClear;
     Canvas.Pen.Color:= clGray;
     Canvas.Rectangle( ClientRect);
end;

//plus petit intervalle qui laisse la place d'écrire les minutes
function TcJauge_Temps.Minutes_par_graduation: Integer;
const
     Intervalles: array[0..5] of Integer= (1, 2, 5, 10, 15, 30);
var
   i, Largeur: Integer;
begin
     Largeur:= Canvas.TextWidth( '000') + 8;
     for i:= Low( Intervalles) to High( Intervalles)
     do
       begin
       Result:= Intervalles[i];
       if x_from_t( Result / MinsPerDay) >= Largeur
       then
           exit;
       end;
     Result:= 60;
end;

procedure TcJauge_Temps.Dessine_Graduations;
var
   Pas, Minute, x: Integer;
begin
     if FDuree <= 0
     then
         exit;
     Canvas.Pen .Color:= clGray;
     Canvas.Font.Color:= clBlack;
     Pas:= Minutes_par_graduation;
     Minute:= Pas;
     while Minute / MinsPerDay < FDuree
     do
       begin
       x:= x_from_t( Minute / MinsPerDay);
       Canvas.Line( x, 0, x, ClientHeight);
       Canvas.TextOut( x - Canvas.TextWidth( IntToStr( Minute)) - 2,
                       (ClientHeight - Canvas.TextHeight( '0')) div 2,
                       IntToStr( Minute));
       Inc( Minute, Pas);
       end;
end;

procedure TcJauge_Temps.Dessine_Taquets;
var
   i, x: Integer;
begin
     if FDuree <= 0
     then
         exit;
     Canvas.Brush.Style:= bsSolid;
     Canvas.Brush.Color:= Taquet_Couleur;
     for i:= Low( FTaquets) to High( FTaquets)
     do
       begin
       x:= x_from_t( FTaquets[i].t);
       Canvas.FillRect( x-1, 0, x+1, ClientHeight div 3);
       end;
end;

procedure TcJauge_Temps.Dessine_Curseur;
var
   x: Integer;
begin
     x:= x_from_t( FPosition);
     Canvas.Brush.Style:= bsSolid;
     Canvas.Brush.Color:= clRed;
     Canvas.FillRect( x-1, 0, x+2, ClientHeight);
end;

procedure TcJauge_Temps.Paint;
begin
     Dessine_Fond;
     Dessine_Graduations;
     Dessine_Taquets;
     Dessine_Curseur;
end;

procedure TcJauge_Temps.Deplace( _t: TDateTime);
begin
     if FDuree <= 0
     then
         exit;
     Position:= EnsureRange( _t, 0, FDuree);
     if Assigned( OnDeplace)
     then
         OnDeplace( Position);
end;

procedure TcJauge_Temps.MouseDown( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer);
begin
     inherited MouseDown( _Button, _Shift, _X, _Y);
     if mbLeft <> _Button
     then
         exit;
     FGlisse:= True;
     Deplace( t_from_x( _X));
end;

procedure TcJauge_Temps.MouseMove( _Shift: TShiftState; _X, _Y: Integer);
begin
     inherited MouseMove( _Shift, _X, _Y);
     if not Glisse
     then
         exit;
     FGlisse:= ssLeft in _Shift; //relâchement non reçu
     Deplace( t_from_x( _X));
end;

procedure TcJauge_Temps.MouseUp( _Button: TMouseButton; _Shift: TShiftState; _X, _Y: Integer);
begin
     inherited MouseUp( _Button, _Shift, _X, _Y);
     if (mbLeft <> _Button) or not Glisse
     then
         exit;
     FGlisse:= False;
     Deplace( t_from_x( _X)); //les derniers mouvements ont pu être regroupés
end;

function TcJauge_Temps.DoMouseWheel( _Shift: TShiftState; _WheelDelta: Integer; _MousePos: TPoint): Boolean;
begin
     Result:= True;
     Deplace( FPosition - Sign( _WheelDelta) * Molette_secondes / SecsPerDay);
end;

end.
