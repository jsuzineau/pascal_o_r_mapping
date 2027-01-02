unit ufjsKaraoke;

{$mode objfpc}{$H+}

interface

uses
    udmDatabase,
    uMise_a_jour_Base,
    uhFichier_Audio,
    upooltexte,
    ufTexte_dsb,
    ufChargement,
    ufTiming,
    ufTiming_Preparation,
    ufPlay,
 LCLIntf, Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls, Math;

type

 { TfjsKaraoke }

 TfjsKaraoke = class(TForm)
  bChargement: TButton;
  bPreparation: TButton;
  bTexte: TButton;
  bPlay: TButton;
  tPlace: TTimer;
  tShow: TTimer;
  procedure bChargementClick(Sender: TObject);
  procedure bPlayClick(Sender: TObject);
  procedure bPreparationClick(Sender: TObject);
  procedure bTexteClick(Sender: TObject);
  procedure FormCreate(Sender: TObject);
  procedure FormShow(Sender: TObject);
  procedure tPlaceTimer(Sender: TObject);
  procedure tShowTimer(Sender: TObject);
 //Placement des fenêtres au démarrage
 private
   function Taille_cadre( _f: TForm): TPoint;
   procedure Place_Fenetres;
 end;

var
 fjsKaraoke: TfjsKaraoke;

implementation

{$R *.lfm}

{ TfjsKaraoke }

procedure TfjsKaraoke.FormCreate(Sender: TObject);
begin
     Caption:= Caption+' - '+dmDatabase.jsDataConnexion.Base_sur;
     Mise_a_jour_Base;
     pooltexte.ToutCharger;
     Fichier_Audio_Initialise;
end;

procedure TfjsKaraoke.FormShow(Sender: TObject);
begin
     tShow.Enabled:= True;
end;

procedure TfjsKaraoke.tShowTimer(Sender: TObject);
begin
     tShow.Enabled:= False;
     bPlay.Click;
     tPlace.Enabled:= True;
end;

//laisse le temps à fPlay de se dimensionner et au système d'ajouter les cadres
procedure TfjsKaraoke.tPlaceTimer(Sender: TObject);
begin
     tPlace.Enabled:= False;
     Place_Fenetres;
end;

//taille de la fenêtre avec sa barre de titre et ses bordures
function TfjsKaraoke.Taille_cadre( _f: TForm): TPoint;
var
   R: TRect;
begin
     if 0 = GetWindowRect( _f.Handle, R)
     then
         Result:= Point( _f.Width, _f.Height)
     else
         Result:= Point( R.Right - R.Left, R.Bottom - R.Top);
end;

//fjsKaraoke à droite de fPlay, sommets alignés, et fTiming en dessous
procedure TfjsKaraoke.Place_Fenetres;
var
   Cadre: TPoint;
begin
     Cadre:= Taille_cadre( fPlay);
     Left:= fPlay.Left + Cadre.X;
     Top := fPlay.Top;
     fTiming.Top:= fPlay.Top + Max( Cadre.Y, Taille_cadre( Self).Y);
end;

procedure TfjsKaraoke.bChargementClick(Sender: TObject);
begin
     fChargement.Show;
end;

procedure TfjsKaraoke.bTexteClick(Sender: TObject);
begin
     fTexte_dsb.Execute;
end;

procedure TfjsKaraoke.bPlayClick(Sender: TObject);
begin
     fTiming.Execute;
end;

procedure TfjsKaraoke.bPreparationClick(Sender: TObject);
begin
     fTiming_Preparation.Execute;
end;

end.

