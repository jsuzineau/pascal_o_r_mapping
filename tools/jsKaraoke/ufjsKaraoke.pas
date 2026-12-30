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
    ufTiming_dsb,
 Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls;

type

 { TfjsKaraoke }

 TfjsKaraoke = class(TForm)
  bChargement: TButton;
  bPreparation: TButton;
  bTexte: TButton;
  bPlay: TButton;
  bTiming: TButton;
  tShow: TTimer;
  procedure bChargementClick(Sender: TObject);
  procedure bPlayClick(Sender: TObject);
  procedure bPreparationClick(Sender: TObject);
  procedure bTexteClick(Sender: TObject);
  procedure bTimingClick(Sender: TObject);
  procedure FormCreate(Sender: TObject);
  procedure FormShow(Sender: TObject);
  procedure tShowTimer(Sender: TObject);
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
     Left:= 0;
end;

procedure TfjsKaraoke.bChargementClick(Sender: TObject);
begin
     fChargement.Show;
end;

procedure TfjsKaraoke.bTexteClick(Sender: TObject);
begin
     fTexte_dsb.Execute;
end;

procedure TfjsKaraoke.bTimingClick(Sender: TObject);
begin
     fTiming_dsb.Execute;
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

