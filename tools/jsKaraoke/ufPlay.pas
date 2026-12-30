unit ufPlay;

{$mode ObjFPC}{$H+}

interface

uses
    uBatpro_StringList,
    uPublieur,
    ublTexte,
    ublTiming,
 Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
 LCLIntf, LCLType;

const
     //zone cliente en 9:16, agrandie x2 par OBS pour une sortie 1080 x 1920
     Smartphone_Largeur= 540;
     Smartphone_Hauteur= 960;

type
 TfPlay_Format= (fpf_Zoom, fpf_Smartphone);
 TfPlay_Textes= array[0..2] of String; //Cyrillique, Translitteration, Francais

 { TfPlay }

 TfPlay
 =
  class(TForm)
   mFrancais: TMemo;
   mTranslitteration: TMemo;
    mCyrillique: TMemo;
    tShow: TTimer;
    procedure FormResize(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure tShowTimer(Sender: TObject);
  //Gestion du cycle de vie
  public
    constructor Create( _Owner: TComponent); override;
    destructor Destroy; override;
  public
    pOnShow: TAbonnement_Objet_Proc;
    procedure _from( _bl, _blOld:TblTiming);
  //Format d'affichage
  //fpf_Zoom      : 16:9, mémos, police de la conception, réduite seulement
  //                dans le mémo dont le texte est trop long (caméra virtuelle Zoom)
  //fpf_Smartphone: 9:16, texte dessiné avec la plus grande police qui tient
  private
    FFormat_affichage: TfPlay_Format;
    Zoom_Bounds: TRect;
    procedure SetFormat_affichage( _Value: TfPlay_Format);
    procedure Dimensionne_Zoom;
    procedure Dimensionne_Smartphone;
  public
    property Format_affichage: TfPlay_Format read FFormat_affichage write SetFormat_affichage;
  //Rendu Zoom : police ajustée mémo par mémo
  private
    Hauteur_police_zoom: Integer; //hauteur normale, celle de la conception
    function  Tient_zoom( _Texte: String; _Hauteur_police: Integer): Boolean;
    procedure Ajuste_police_memo( _m: TMemo; _Texte: String);
    procedure Ajuste_polices_zoom;
  //Rendu smartphone
  private
    pb: TPaintBox;
    Mesure: TBitmap; //canevas de mesure, disponible même fenêtre cachée
    Textes: TfPlay_Textes;
    Hauteur_police: Integer;
    procedure pbPaint( Sender: TObject);
    function  Zone_texte: TRect;
    function  Ecart( _Hauteur_police: Integer): Integer;
    procedure Police( _Canvas: TCanvas; _Hauteur_police: Integer);
    function  Hauteur_bloc( _Canvas: TCanvas; _s: String; _Largeur: Integer; out _Largeur_texte: Integer): Integer;
    function  Hauteur_totale( _Canvas: TCanvas;
                              const _Textes: TfPlay_Textes;
                              _Hauteur_police: Integer;
                              out _Deborde: Boolean
                              ): Integer;
    function  Tient( const _Textes: TfPlay_Textes; _Hauteur_police: Integer): Boolean;
    function  Hauteur_police_max( const _Textes: TfPlay_Textes): Integer;
    procedure Ajuste_police;
  public
    //hauteur de police (pixels) qu'aurait le texte de _bl en 9:16
    function Hauteur_police_pour( _bl: TblTiming): Integer;
  end;

function fPlay_Textes_from_( _bl: TblTiming): TfPlay_Textes;

var
 fPlay: TfPlay;

implementation

{$R *.lfm}

const
     Flags_texte= DT_CENTER or DT_WORDBREAK or DT_NOPREFIX;
     Marge_zoom              = 8; //marges internes des mémos
     Hauteur_police_zoom_mini= 8;

function fPlay_Textes_from_( _bl: TblTiming): TfPlay_Textes;
var
   blT: TblTexte;
begin
     Result[0]:= '';
     Result[1]:= '';
     Result[2]:= '';
     if nil = _bl
     then
         exit;
     if not Affecte( blT, TblTexte, _bl.Texte_bl)
     then
         exit;
     Result[0]:= Trim( blT.Cyrillique      );
     Result[1]:= Trim( blT.Translitteration);
     Result[2]:= Trim( blT.Francais        );
end;

{ TfPlay }

constructor TfPlay.Create( _Owner: TComponent);
begin
     inherited Create( _Owner);
     FFormat_affichage:= fpf_Zoom;
     Zoom_Bounds:= Rect( 0, 0, 0, 0);
     Hauteur_police:= 32;
     Hauteur_police_zoom:= Abs( mCyrillique.Font.Height);

     Mesure:= TBitmap.Create;
     Mesure.SetSize( 1, 1);

     pb:= TPaintBox.Create( Self);
     pb.Parent := Self;
     pb.Align  := alClient;
     pb.Visible:= False;
     pb.OnPaint:= @pbPaint;
end;

destructor TfPlay.Destroy;
begin
     FreeAndNil( Mesure);
     inherited Destroy;
end;

procedure TfPlay.tShowTimer(Sender: TObject);
begin
     tShow.Enabled:= False;
     Left:= 0;
     case Format_affichage
     of
       fpf_Zoom      : Dimensionne_Zoom;
       fpf_Smartphone: Dimensionne_Smartphone;
       end;
     if Assigned( pOnShow) then pOnShow;
end;

procedure TfPlay.Dimensionne_Zoom;
var
   m_Height: Integer;
begin
     ClientWidth:= Trunc( ClientHeight*16/9);

     m_Height:= ClientHeight div 3;
     mCyrillique.Height:= m_Height;
     mFrancais  .Height:= m_Height;
     Ajuste_polices_zoom;
end;

//vrai si _Texte tient en entier dans un mémo (un tiers de la fenêtre)
function TfPlay.Tient_zoom( _Texte: String; _Hauteur_police: Integer): Boolean;
var
   Largeur, Largeur_texte, Hauteur: Integer;
begin
     Police( Mesure.Canvas, _Hauteur_police);
     Largeur:= ClientWidth - Marge_zoom;
     Hauteur:= Hauteur_bloc( Mesure.Canvas, _Texte, Largeur, Largeur_texte);
     Result:=     (Hauteur       <= ClientHeight div 3)
              and (Largeur_texte <= Largeur           );
end;

//hauteur normale, réduite seulement si _Texte est trop long
procedure TfPlay.Ajuste_police_memo( _m: TMemo; _Texte: String);
var
   H: Integer;
begin
     H:= Hauteur_police_zoom;
     while (H > Hauteur_police_zoom_mini) and not Tient_zoom( _Texte, H)
     do
       H:= H - 1;
     _m.Font.Height:= -H;
end;

procedure TfPlay.Ajuste_polices_zoom;
begin
     Ajuste_police_memo( mCyrillique      , Textes[0]);
     Ajuste_police_memo( mTranslitteration, Textes[1]);
     Ajuste_police_memo( mFrancais        , Textes[2]);
end;

procedure TfPlay.Dimensionne_Smartphone;
begin
     Top:= 0;
     ClientWidth := Smartphone_Largeur;
     ClientHeight:= Smartphone_Hauteur;
     Ajuste_police;
     pb.Invalidate;
end;

procedure TfPlay.SetFormat_affichage( _Value: TfPlay_Format);
var
   Smartphone: Boolean;
begin
     if _Value = FFormat_affichage
     then
         exit;

     Smartphone:= fpf_Smartphone = _Value;
     if Smartphone
     then
         Zoom_Bounds:= BoundsRect
     else if not IsRectEmpty( Zoom_Bounds)
     then
         BoundsRect:= Zoom_Bounds;
     FFormat_affichage:= _Value;

     mCyrillique      .Visible:= not Smartphone;
     mTranslitteration.Visible:= not Smartphone;
     mFrancais        .Visible:= not Smartphone;
     pb               .Visible:=     Smartphone;
     tShow.Enabled:= True;
end;

procedure TfPlay.FormShow(Sender: TObject);
begin
     tShow.Enabled:= True;
end;

procedure TfPlay.FormResize(Sender: TObject);
begin
     tShow.Enabled:= True;
end;

procedure TfPlay._from(_bl, _blOld: TblTiming);
var
   blT, blT_Old: TblTexte;
   T_OK, T_Old_OK: Boolean;
   function T_from_( _bl: TblTiming; out _blT: TblTexte): Boolean;
   begin
        Result:= Assigned( _bl);
        if not Result then exit;

        Result:= Affecte( _blT    , TblTexte, _bl.Texte_bl);
   end;
begin
     T_OK    := T_from_( _bl   , blT    );
     T_Old_OK:= T_from_( _blOld, blT_Old);
     Textes:= fPlay_Textes_from_( _bl);
     if fpf_Zoom = Format_affichage
     then
         Ajuste_polices_zoom;

     mTranslitteration.Lines.Clear;
     mFrancais        .Lines.Clear;
     mCyrillique      .Lines.Clear;

     //if T_Old_OK then mTranslitteration.Lines.Add( blT_Old.Translitteration);
     if T_OK     then mTranslitteration.Lines.Add( blT    .Translitteration);

     //if T_Old_OK then mFrancais.Lines.Add( blT_Old.Francais);
     if T_OK     then mFrancais.Lines.Add( blT    .Francais);

     //if T_Old_OK then mCyrillique.Lines.Add( blT_Old.Cyrillique);
     if T_OK     then mCyrillique.Lines.Add( blT    .Cyrillique);

     if fpf_Smartphone <> Format_affichage
     then
         exit;
     Ajuste_police;
     pb.Invalidate;
end;

//zone d'écriture : la zone cliente 9:16 moins une marge de 1/20 de la largeur
function TfPlay.Zone_texte: TRect;
var
   Marge: Integer;
begin
     Marge:= Smartphone_Largeur div 20;
     Result:= Rect( Marge, Marge, Smartphone_Largeur - Marge, Smartphone_Hauteur - Marge);
end;

//espace vertical entre deux blocs de texte
function TfPlay.Ecart( _Hauteur_police: Integer): Integer;
begin
     Result:= _Hauteur_police div 2;
end;

procedure TfPlay.Police( _Canvas: TCanvas; _Hauteur_police: Integer);
begin
     _Canvas.Font.Assign( mCyrillique.Font);
     _Canvas.Font.Height:= -_Hauteur_police;
end;

//hauteur du texte coupé en lignes sur _Largeur,
//_Largeur_texte dépasse _Largeur si un mot seul est trop long
function TfPlay.Hauteur_bloc( _Canvas: TCanvas;
                              _s: String;
                              _Largeur: Integer;
                              out _Largeur_texte: Integer
                              ): Integer;
var
   R: TRect;
begin
     Result:= 0;
     _Largeur_texte:= 0;
     if '' = _s
     then
         exit;
     R:= Rect( 0, 0, _Largeur, 0);
     DrawText( _Canvas.Handle, PChar( _s), Length( _s), R, Flags_texte or DT_CALCRECT);
     Result        := R.Bottom - R.Top;
     _Largeur_texte:= R.Right  - R.Left;
end;

//hauteur des trois blocs empilés avec leurs écarts
function TfPlay.Hauteur_totale( _Canvas: TCanvas;
                                const _Textes: TfPlay_Textes;
                                _Hauteur_police: Integer;
                                out _Deborde: Boolean
                                ): Integer;
var
   i: Integer;
   Largeur, Largeur_texte, Hauteur: Integer;
begin
     Result:= 0;
     _Deborde:= False;
     Police( _Canvas, _Hauteur_police);
     Largeur:= Zone_texte.Width;
     for i:= Low( _Textes) to High( _Textes)
     do
       begin
       Hauteur:= Hauteur_bloc( _Canvas, _Textes[i], Largeur, Largeur_texte);
       if Largeur_texte > Largeur
       then
           _Deborde:= True;
       if 0 = Hauteur
       then
           continue;
       if Result > 0
       then
           Inc( Result, Ecart( _Hauteur_police));
       Inc( Result, Hauteur);
       end;
end;

function TfPlay.Tient( const _Textes: TfPlay_Textes; _Hauteur_police: Integer): Boolean;
var
   Deborde: Boolean;
begin
     Result:=     (Hauteur_totale( Mesure.Canvas, _Textes, _Hauteur_police, Deborde) <= Zone_texte.Height)
              and not Deborde;
end;

procedure TfPlay.Ajuste_police;
begin
     Hauteur_police:= Hauteur_police_max( Textes);
end;

function TfPlay.Hauteur_police_pour( _bl: TblTiming): Integer;
begin
     Result:= Hauteur_police_max( fPlay_Textes_from_( _bl));
end;

//plus grande hauteur de police pour laquelle tout le texte tient (dichotomie)
function TfPlay.Hauteur_police_max( const _Textes: TfPlay_Textes): Integer;
var
   Mini, Maxi, Milieu: Integer;
begin
     Mini:= 6;
     Maxi:= Zone_texte.Height;
     while Mini < Maxi
     do
       begin
       Milieu:= (Mini + Maxi + 1) div 2;
       if Tient( _Textes, Milieu)
       then
           Mini:= Milieu
       else
           Maxi:= Milieu - 1;
       end;
     Result:= Mini;
end;

//blocs centrés horizontalement, l'ensemble centré verticalement
procedure TfPlay.pbPaint( Sender: TObject);
var
   Zone, R: TRect;
   i, y, Hauteur, Largeur_texte: Integer;
   Deborde: Boolean;
begin
     pb.Canvas.Brush.Color:= clWhite;
     pb.Canvas.FillRect( pb.ClientRect);
     pb.Canvas.Brush.Style:= bsClear;

     Zone:= Zone_texte;
     y:= Zone.Top + (Zone.Height - Hauteur_totale( pb.Canvas, Textes, Hauteur_police, Deborde)) div 2;
     for i:= Low( Textes) to High( Textes)
     do
       begin
       Hauteur:= Hauteur_bloc( pb.Canvas, Textes[i], Zone.Width, Largeur_texte);
       if 0 = Hauteur
       then
           continue;
       R:= Rect( Zone.Left, y, Zone.Right, y + Hauteur);
       DrawText( pb.Canvas.Handle, PChar( Textes[i]), Length( Textes[i]), R, Flags_texte);
       Inc( y, Hauteur + Ecart( Hauteur_police));
       end;
end;

end.
