unit ufTiming;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2024 Jean SUZINEAU - MARS42                                       |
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

interface

uses
    uClean,
    uChamps,
    uDataUtilsU,
    uBatpro_Ligne,
    ublTexte,
    ublTiming,

    uPool,
    upoolTexte,
    upoolTiming,

    uhLecture,

    //Pascal_uf_pc_uses_pas_aggregation

    uDockable,
    udkTexte_display_1,
    udkTexte_display_3,
    udkTiming_display,
    ufPlay,
    ucDockableScrollbox,
  Messages, SysUtils, Variants, Classes, Graphics, Controls, Forms,
  Dialogs, DBCtrls, Grids, DBGrids, ActnList, StdCtrls, ComCtrls, Buttons,
  ExtCtrls, DB,StrUtils,Math;

type

 { TfTiming }

 TfTiming
 =
  class(TForm)
   aMoins: TAction;
   aPlus: TAction;
   al: TActionList;
   bPlay: TButton;
   bRecord: TButton;
   bfPlay: TButton;
   bPause: TButton;
   bFin: TButton;
   cbAccrocher_Timing: TCheckBox;
   cb: TComboBox;
   cbTiming_modifiable: TCheckBox;
    dsb: TDockableScrollbox;
    dsbTiming: TDockableScrollbox;
    Label3: TLabel;
    lStart: TLabel;
    Panel1: TPanel;
    pTop: TPanel;
    Panel4: TPanel;
    Splitter2: TSplitter;
    tShow: TTimer;
    procedure aMoinsExecute(Sender: TObject);
    procedure aPlusExecute(Sender: TObject);
    procedure bFinClick(Sender: TObject);
    procedure bfPlayClick(Sender: TObject);
    procedure bPauseClick(Sender: TObject);
    procedure bPlayClick(Sender: TObject);
    procedure bRecordClick(Sender: TObject);
    procedure cbSelect(Sender: TObject);
    procedure cbTiming_modifiableChange(Sender: TObject);
    procedure dsbSelect(Sender: TObject);
    procedure dsbTimingSelect(Sender: TObject);
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure tShowTimer(Sender: TObject);
  public
    { Déclarations publiques }
    pool: TpoolTexte;
    function Execute: Boolean;
  //Rafraichissement
  protected
    procedure _from_pool;
  //Texte
  private
    blTexte: TblTexte;
    procedure _from_Texte;
  //Select
  private
    Select_running: Boolean;
  //Lecture
  private
    hLecture: ThLecture;
    procedure lStart_from_Start;
    procedure hLecturePlace( _bl, _blOld: TblTiming);
    procedure Cas_particulier_420( _bl: TblTiming);
  //Timing modifiable
  private
    procedure _from_cbTiming_modifiable;
  //fPlay
  private
    procedure fPlayShow;
  end;

function fTiming: TfTiming;

implementation

{$R *.lfm}

var
   FfTiming: TfTiming;

function fTiming: TfTiming;
begin
     Clean_Get( Result, FfTiming, TfTiming);
end;

{ TfTiming }

procedure TfTiming.FormCreate(Sender: TObject);
begin
     pool:= poolTexte;
     inherited;
     dsb.Classe_dockable:= TdkTexte_display_1;//TdkTexte_display_3;
     dsb.Classe_Elements:= TblTexte;
     dsbTiming.Classe_dockable:= TdkTiming_display;
     dsbTiming.Classe_Elements:= TblTiming;
     //Pascal_uf_pc_initialisation_pas_Aggregation
     Select_running:= False;
     hLecture:= ThLecture.Create;
     hLecture.OnPlace:= @hLecturePlace;
     fPlay.pOnShow:= @fPlayShow;
end;

procedure TfTiming.FormDestroy(Sender: TObject);
begin
     FreeAndNil( hLecture);
     inherited;
end;

procedure TfTiming.dsbSelect(Sender: TObject);
var
   iDockable: Integer;
   dk: TDockable;
begin
     if not cbTiming_modifiable.Checked
     then
         exit;

     if Select_running
     then
         exit;

     try
        Select_running:= True;
        dsb.Get_bl( blTexte);
        _from_Texte;
        dsb.Center_Index_Visible( dsb.Index);
        iDockable:= dsb.iDockable_from_Index( dsb.Index);
        dsb.Get_Dockable( iDockable, dk);
        if Assigned( dk)
        then
            dk.Do_DockableScrollbox_Selection;

        hLecture.Enregistre( blTexte);
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming.dsbTimingSelect(Sender: TObject);
var
   bl: TblTiming;
begin
     if Select_running
     then
         exit;

     dsbTiming.Get_bl( bl);
     if nil = bl
     then
         exit;

     hLecture.Recale( bl.t);
     lStart_from_Start;
end;

procedure TfTiming.lStart_from_Start;
begin
     lStart.Caption:= FormatDateTime( 'hh:nn:ss', hLecture.Start);
end;

procedure TfTiming.aPlusExecute(Sender: TObject);
begin
     hLecture.Decale( (1/3600)/24);
     lStart_from_Start;
end;

procedure TfTiming.aMoinsExecute(Sender: TObject);
begin
     hLecture.Decale( -(1/3600)/24);
     lStart_from_Start;
end;

procedure TfTiming.bFinClick(Sender: TObject);
begin
     dsbTiming.Goto_Dernier;
end;

procedure TfTiming.bfPlayClick(Sender: TObject);
begin
     fPlay.Show;
     fPlayShow;
end;

procedure TfTiming.bPauseClick(Sender: TObject);
begin
     hLecture.Pause_Continue;
     bPause.Caption:= IfThen( hLecture.En_cours, 'Pause', 'Continue');
end;

procedure TfTiming.bRecordClick(Sender: TObject);
begin
     hLecture.Enregistrement_Demarre;
     lStart_from_Start;
end;

procedure TfTiming.cbSelect(Sender: TObject);
begin
     udkTexte_display_1_Field:= cb.Text;
end;

procedure TfTiming.cbTiming_modifiableChange(Sender: TObject);
begin
     _from_cbTiming_modifiable;
end;

procedure TfTiming._from_cbTiming_modifiable;
begin
     udkTiming_display_Modifiable:= cbTiming_modifiable.Checked;
     bRecord.Visible:= udkTiming_display_Modifiable;
     pTop.ClientHeight
     :=
       IfThen
        (
        udkTiming_display_Modifiable,
        bRecord.Top+bRecord.Height,
        cb     .Top+cb     .Height
        );
end;

procedure TfTiming.fPlayShow;
begin
     Caption:= Format( '%s: fPlay - %d x %d',[ClassName,fPlay.ClientWidth,fPlay.ClientHeight]);
end;

procedure TfTiming.bPlayClick(Sender: TObject);
begin
     hLecture.Demarre;
     lStart_from_Start;
end;

procedure TfTiming.hLecturePlace( _bl, _blOld: TblTiming);
var
   Texte_Index : Integer;
   Timing_Index: Integer;
begin
     try
        Select_running:= True; //pour désactiver TfTiming.dsbSelect(Sender: TObject);

        Texte_Index:= poolTexte.slFiltre.IndexOfObject( _bl.Texte_bl);
        dsb.Index:= Texte_Index;
        fPlay._from( _bl, _blOld);

        if cbAccrocher_Timing.Checked
        then
            begin
            Timing_Index:= poolTiming.slFiltre.IndexOfObject( _bl);
            dsbTiming.Index:= Timing_Index;
            end;
        Cas_particulier_420( _bl);
     finally
            Select_running:= False;
            end;
end;

//Texte non lié à l'audio, à traiter plus tard de façon séparée
procedure TfTiming.Cas_particulier_420( _bl: TblTiming);
begin
     if _bl.Texte_id <> 420
     then
         exit;

     fPlay.mCyrillique      .Font.Size:= 20;
     fPlay.mFrancais        .Font.Size:= 20;
     fPlay.mTranslitteration.Font.Size:= 20;
end;

function TfTiming.Execute: Boolean;
begin
     _from_cbTiming_modifiable;
     pool.ToutCharger;
     _from_pool;

     poolTiming.ToutCharger;
     poolTiming.TrierFiltre;
     dsbTiming.sl:= poolTiming.slFiltre;
     Result:= True;

     hLecture.Initialise( blTiming_from_sl( dsbTiming.sl, 0));
     fPlay.Format_affichage:= fpf_Zoom; //caméra virtuelle Zoom
     fPlay._from( hLecture.blPlay, nil);

     Show;
     bfPlay.Click;
end;

procedure TfTiming._from_pool;
begin
     dsb.sl:= pool.slFiltre;
     //dsb.sl:= pool.T;
end;

procedure TfTiming._from_Texte;
begin
     Champs_Affecte( blTexte,[ ]);//laissé vide pour l'instant

     //Pascal_uf_pc_charge_pas_Aggregation
end;

procedure TfTiming.FormShow(Sender: TObject);
begin
     tShow.Enabled:= True;
end;

procedure TfTiming.tShowTimer(Sender: TObject);
begin
     tShow.Enabled:= False;
     _from_pool;
     Left:= 0;

end;

initialization
              Clean_Create ( FfTiming, TfTiming);
finalization
              Clean_Destroy( FfTiming);
end.
