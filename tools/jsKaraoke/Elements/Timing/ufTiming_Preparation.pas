unit ufTiming_Preparation;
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

//Préparation des timings : réglage précis des ticks sur la forme d'onde
//du fichier audio, avec lecture locale.

interface

uses
    uClean,
    uEXE_INI,
    ublFichier_Audio,
    upoolFichier_Audio,
    uhFichier_Audio,
    uhPrise,
    uhMorceaux,
    ublTexte,
    upoolTexte,
    ublTiming,
    upoolTiming,
    uDockable,
    udkTexte_display_1,
    udkTiming_Preparation,
    uOnde,
    ucOnde,
    uhAudio,
    ufPlay,
 Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
 LCLType, ActnList, Spin, ucDockableScrollbox;

type
 //timing et hauteur de police de son texte en 9:16
 TTexte_long
 =
  record
    bl: TblTiming;
    Hauteur_police: Integer;
  end;
 TTexte_long_array= array of TTexte_long;

 { TfTiming_Preparation }

 TfTiming_Preparation
 =
  class(TForm)
  aCale: TAction;
  aDroite: TAction;
  aDroite_rapide: TAction;
  aEnregistrer: TAction;
  aGauche: TAction;
  aGauche_rapide: TAction;
  aLecture: TAction;
  aTexte_precedent: TAction;
  aTexte_suivant: TAction;
  aTick_ici: TAction;
  al: TActionList;
  bAjouter_Timing: TButton;
  bEnregistrer: TButton;
  bLecture: TButton;
  bOuvrir: TButton;
  bPrecedent: TButton;
  bSuivant: TButton;
  bTexte_long: TButton;
  bTick_ici: TButton;
  cbCalage: TCheckBox;
  cbModifier_Liste: TCheckBox;
  cbFichier_Audio: TComboBox;
  cbLangue: TComboBox;
  cbMorceau: TComboBox;
  cbSmartphone: TCheckBox;
  dsbTexte: TDockableScrollbox;
  dsbTiming: TDockableScrollbox;
  lAide: TLabel;
  lAjout: TLabel;
  lCorrection: TLabel;
  lFichier: TLabel;
  lLangue: TLabel;
  lMorceau: TLabel;
  lPosition: TLabel;
  lTexte_Ajout: TLabel;
  od: TOpenDialog;
  pAjout: TPanel;
  pMorceau: TPanel;
  pOnde: TPanel;
  pTop: TPanel;
  sbOnde: TScrollBar;
  seTexte_id: TSpinEdit;
  Splitter1: TSplitter;
  Splitter2: TSplitter;
  tPosition: TTimer;
  procedure bAjouter_TimingClick(Sender: TObject);
  procedure aCaleExecute(Sender: TObject);
  procedure aClavierUpdate(Sender: TObject);
  procedure aDroiteExecute(Sender: TObject);
  procedure aDroite_rapideExecute(Sender: TObject);
  procedure aEnregistrerExecute(Sender: TObject);
  procedure aGaucheExecute(Sender: TObject);
  procedure aGauche_rapideExecute(Sender: TObject);
  procedure aLectureExecute(Sender: TObject);
  procedure aTexte_precedentExecute(Sender: TObject);
  procedure aTexte_suivantExecute(Sender: TObject);
  procedure aTick_iciExecute(Sender: TObject);
  procedure bOuvrirClick(Sender: TObject);
  procedure bPrecedentClick(Sender: TObject);
  procedure bSuivantClick(Sender: TObject);
  procedure bTexte_longClick(Sender: TObject);
  procedure bTick_iciClick(Sender: TObject);
  procedure cbSmartphoneChange(Sender: TObject);
  procedure cbModifier_ListeChange(Sender: TObject);
  procedure cbLangueSelect(Sender: TObject);
  procedure cbMorceauSelect(Sender: TObject);
  procedure dsbTexteSelect(Sender: TObject);
  procedure dsbTimingSelect(Sender: TObject);
  procedure FormClose(Sender: TObject; var CloseAction: TCloseAction);
  procedure FormCreate(Sender: TObject);
  procedure FormDestroy(Sender: TObject);
  procedure FormKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
  procedure FormKeyUp(Sender: TObject; var Key: Word; Shift: TShiftState);
  procedure sbOndeScroll(Sender: TObject; ScrollCode: TScrollCode;
   var ScrollPos: Integer);
  procedure seTexte_idChange(Sender: TObject);
  procedure tPositionTimer(Sender: TObject);
  //Exécution
  public
    function Execute: Boolean;
  //Audio
  private
    hAudio: ThAudio;
    procedure Charge_Fichier( _NomFichier: String);
    procedure Ferme_Fichier;
    procedure Lecture_Bascule;
    procedure Place_Curseur( _t: Double);
    procedure lPosition_from_Curseur;
  //Fichier audio
  private
    hFichier_Audio: ThFichier_Audio;
    procedure hFichier_AudioLibere( Sender: TObject);
    procedure hFichier_AudioChange( Sender: TObject);
    procedure _from_Fichier_Audio;
    function Assure_Fichier_Audio( _NomFichier: String): TblFichier_Audio;
  //Forme d'onde
  private
    cOnde: TcOnde;
    Onde: TOnde;
    Calcul: TOnde_Calcul;
    procedure Annule_Calcul;
    procedure Calcul_Fin( _Onde: TOnde; _sError: String);
    procedure cOndeClic( _t: Double);
    procedure cOndeVue_Change( Sender: TObject);
    procedure sbOnde_from_cOnde;
  //Correction de latence
  private
    tReference: Double; //attaque repérée sur l'onde, pour le calage au clavier
    procedure Cale( _t: Double);
    procedure lCorrection_from_Correction;
  //Sous-titrage : fPlay et la liste suivent le curseur
  private
    blCourant: TblTiming;
    Select_running: Boolean;
    procedure Suit_Timing;
    procedure Timing_from_t( _t: Double; out _bl, _blPrecedent: TblTiming);
    procedure dsbTiming_from_Courant;
  //Enregistrement : un timing à chaque texte sélectionné pendant l'écoute
  private
    hPrise: ThPrise;
    Touche_enfoncee: Boolean; //pour ignorer la répétition automatique
    procedure Demarre_Enregistrement;
    procedure Arrete_Enregistrement;
    procedure _from_Enregistrement;
    procedure Enregistre( _t: Double);
    function Premier_appui: Boolean;
    procedure Texte_suivant;
  //Raccourcis clavier
  private
    Quitte_Liste_Count: Integer; //passages de tPosition restants après un choix
    procedure Choix_fait;
    procedure Quitte_Liste;
    function Saisie_en_cours: Boolean;
  //Liste des textes
  private
    procedure Place_Index( _dsb: TDockableScrollbox; _i: Integer);
    function iTexte_attendu( _t: Double): Integer;
    procedure dsbTexte_Place( _i: Integer);
    procedure dsbTexte_Centre;
  //Ticks
  private
    procedure Modifie_Tick( _bl: TblTiming; _t: Double);
    procedure cOndeTick_Deplace( _bl: TblTiming; _t: Double);
  //Configuration
  private
    function  Lit_Ajustement: Double;
    procedure Ecrit_Ajustement( _Ajustement: Double);
    function  Lit_Smartphone: Boolean;
    procedure Ecrit_Smartphone( _Smartphone: Boolean);
  //Format vidéo de fPlay
  private
    procedure fPlay_from_cbSmartphone;
  //Textes les plus longs : classés par hauteur de police croissante en 9:16
  private
    Textes_longs: TTexte_long_array;
    Textes_longs_Count: Integer; //nombre de timings au moment du classement
    Rang_texte_long: Integer;
    procedure Classe_Textes_longs;
    procedure Va_au_Timing( _bl: TblTiming);
  //Morceaux
  private
    hMorceaux: ThMorceaux;
    Morceaux_Count: Integer; //nombre de timings à la dernière lecture
    procedure Morceaux_from_pool;
    procedure cbMorceau_from_Curseur;
    procedure Va_a_Morceau( _i: Integer);
  //Ajout d'un timing au curseur
  private
    procedure Ajoute_Timing( _Texte_id: Integer; _t: Double);
    procedure Propose_Texte( _Texte_id: Integer);
    procedure seTexte_id_from_Courant;
    procedure lTexte_Ajout_from_seTexte_id;
  end;

function fTiming_Preparation: TfTiming_Preparation;

implementation

{$R *.lfm}

var
   FfTiming_Preparation: TfTiming_Preparation;

function fTiming_Preparation: TfTiming_Preparation;
begin
     Clean_Get( Result, FfTiming_Preparation, TfTiming_Preparation);
end;

function Format_Temps( _t: Double): String;
begin
     Result:= FormatDateTime( 'hh:nn:ss.zzz', _t / SecsPerDay);
end;

{ TfTiming_Preparation }

procedure TfTiming_Preparation.FormCreate(Sender: TObject);
begin
     hAudio:= ThAudio.Create;
     Onde:= nil;
     Calcul:= nil;
     tReference:= 0;
     blCourant:= nil;
     Select_running:= False;
     SetLength( Textes_longs, 0);
     Textes_longs_Count:= -1;
     Rang_texte_long:= -1;

     cOnde:= TcOnde.Create( Self);
     cOnde.Parent:= pOnde;
     cOnde.Align := alClient;
     cOnde.Echelle:= 0.02;
     cOnde.OnClic        := @cOndeClic;
     cOnde.OnTick_Deplace:= @cOndeTick_Deplace;
     cOnde.OnVue_Change  := @cOndeVue_Change;

     dsbTiming.Classe_dockable:= TdkTiming_Preparation;
     dsbTiming.Classe_Elements:= TblTiming;

     dsbTiming.Caption:= ''; //visible quand la liste est vide
     dsbTiming._LectureSeule:= True;

     dsbTexte.Classe_dockable:= TdkTexte_display_1;
     dsbTexte.Classe_Elements:= TblTexte;
     cbLangue.ItemIndex:= cbLangue.Items.IndexOf( udkTexte_display_1_Field);
     hPrise:= ThPrise.Create;
     Touche_enfoncee:= False;
     Quitte_Liste_Count:= 0;
     hMorceaux:= ThMorceaux.Create;
     Morceaux_Count:= -1;

     hFichier_Audio:= ThFichier_Audio.Create( cbFichier_Audio);
     hFichier_Audio.OnLibere:= @hFichier_AudioLibere;
     hFichier_Audio.OnChange:= @hFichier_AudioChange;
end;

procedure TfTiming_Preparation.FormDestroy(Sender: TObject);
begin
     tPosition.Enabled:= False;
     FreeAndNil( hFichier_Audio);
     FreeAndNil( hPrise);
     FreeAndNil( hMorceaux);
     hAudio.Arrete;
     Annule_Calcul;
     cOnde.Onde:= nil;
     FreeAndNil( Onde);
     FreeAndNil( hAudio);
end;

function TfTiming_Preparation.Execute: Boolean;
begin
     poolTiming.ToutCharger;
     poolTiming.TrierFiltre;
     cOnde.slTiming:= poolTiming.slFiltre;
     dsbTexte.sl:= poolTexte.slFiltre;
     hFichier_Audio._from_pool;
     Show;

     hAudio.Ajustement:= Lit_Ajustement;
     lCorrection_from_Correction;

     cbSmartphone.Checked:= Lit_Smartphone;
     fPlay_from_cbSmartphone; //au cas où Checked n'a pas changé

     _from_Fichier_Audio;
     Result:= True;
end;

//les timings du fichier audio courant vont être détruits
procedure TfTiming_Preparation.hFichier_AudioLibere( Sender: TObject);
begin
     blCourant:= nil;
     cOnde.blSelection:= nil;
     dsbTiming.sl:= nil;
     Textes_longs_Count:= -1; //classement à refaire
end;

procedure TfTiming_Preparation.hFichier_AudioChange( Sender: TObject);
begin
     if Visible
     then
         _from_Fichier_Audio;
     if Active
     then
         Choix_fait;
end;

procedure TfTiming_Preparation._from_Fichier_Audio;
var
   bl: TblFichier_Audio;
   Chemin: String;
begin
     hFichier_AudioLibere( nil);
     dsbTiming.sl:= poolTiming.slFiltre;
     Morceaux_from_pool;
     bl:= Fichier_Audio_Courant;
     if nil = bl
     then
         exit;

     dsbTexte_Place( iTexte_attendu( cOnde.Curseur));
     Propose_Texte( bl.Texte_id_debut);

     Chemin:= Fichier_Audio_Chemin( bl);
     if (Chemin = hAudio.NomFichier) and Assigned( Onde)
     then
         exit;
     Ferme_Fichier;
     if FileExists( Chemin)
     then
         Charge_Fichier( Chemin)
     else
         lFichier.Caption:= Chemin+' : introuvable, à indiquer par « Ouvrir audio... »';
end;

//nil si le fichier n'est pas dans la table et que l'utilisateur ne l'ajoute pas
function TfTiming_Preparation.Assure_Fichier_Audio( _NomFichier: String): TblFichier_Audio;
var
   Nom: String;
begin
     Nom:= ExtractFileName( _NomFichier);
     Result:= poolFichier_Audio.Get_by_NomFichier( Nom);
     if Assigned( Result)
     then
         exit;
     if mrYes
        <>
        MessageDlg( Format( 'Ajouter « %s » à la liste des fichiers audio ?', [Nom]),
                    mtConfirmation, [mbYes, mbNo], 0)
     then
         exit;
     Result:= poolFichier_Audio.Nouveau;
     if nil = Result
     then
         exit;
     Result.Libelle       := ChangeFileExt( Nom, '');
     Result.NomFichier    := Nom;
     Result.Texte_id_debut:= 1;
     Result.Save_to_database;
end;

procedure TfTiming_Preparation.bOuvrirClick(Sender: TObject);
var
   bl: TblFichier_Audio;
begin
     if '' <> hAudio.NomFichier
     then
         od.FileName:= hAudio.NomFichier;
     if not od.Execute
     then
         exit;
     bl:= Assure_Fichier_Audio( od.FileName);
     if nil = bl
     then
         exit;
     Fichier_Audio_Ecrit_Chemin( bl, od.FileName);
     if bl.id = poolTiming.nFichier_Audio
     then
         _from_Fichier_Audio
     else
         Fichier_Audio_Choisit( bl); //appelle hFichier_AudioChange
end;

//chaque clic passe au texte suivant dans le classement
procedure TfTiming_Preparation.bTexte_longClick(Sender: TObject);
var
   Nb: Integer;
   T: TTexte_long;
begin
     if Textes_longs_Count <> poolTiming.slFiltre.Count
     then
         Classe_Textes_longs;
     Nb:= Length( Textes_longs);
     if 0 = Nb
     then
         exit;

     Rang_texte_long:= (Rang_texte_long + 1) mod Nb;
     T:= Textes_longs[Rang_texte_long];
     Va_au_Timing( T.bl);
     bTexte_long.Caption:= Format( 'Texte le plus long %d/%d : %d px',
                                   [Rang_texte_long+1, Nb, T.Hauteur_police]);
end;

//tri par insertion, à hauteur égale dans l'ordre des ticks
procedure TfTiming_Preparation.Classe_Textes_longs;
var
   i, j, Nb: Integer;
   T: TTexte_long;
  function Avant( const _a, _b: TTexte_long): Boolean;
  begin
       if _a.Hauteur_police <> _b.Hauteur_police
       then
           Result:= _a.Hauteur_police < _b.Hauteur_police
       else
           Result:= _a.bl.t < _b.bl.t;
  end;
begin
     SetLength( Textes_longs, poolTiming.slFiltre.Count);
     Nb:= 0;
     for i:= 0 to poolTiming.slFiltre.Count-1
     do
       begin
       T.bl:= blTiming_from_sl( poolTiming.slFiltre, i);
       if nil = T.bl
       then
           continue;
       T.Hauteur_police:= fPlay.Hauteur_police_pour( T.bl);
       j:= Nb;
       while (j > 0) and Avant( T, Textes_longs[j-1])
       do
         begin
         Textes_longs[j]:= Textes_longs[j-1];
         Dec( j);
         end;
       Textes_longs[j]:= T;
       Inc( Nb);
       end;
     SetLength( Textes_longs, Nb);
     Textes_longs_Count:= poolTiming.slFiltre.Count;
     Rang_texte_long:= -1;
end;

//place le curseur sur le tick de _bl et le sélectionne dans la liste
procedure TfTiming_Preparation.Va_au_Timing( _bl: TblTiming);
begin
     try
        Select_running:= True; //pour désactiver dsbTimingSelect
        dsbTiming.Index:= poolTiming.slFiltre.IndexOfObject( _bl);
     finally
            Select_running:= False;
            end;
     cOnde.blSelection:= _bl;
     cOnde.Centre( _bl.t * SecsPerDay);
     Place_Curseur( _bl.t * SecsPerDay);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

//table des matières, relue sur une copie triée : slFiltre peut être désordonnée
//après un déplacement de tick
procedure TfTiming_Preparation.Morceaux_from_pool;
var
   i: Integer;
   sl: TslTiming;
begin
     sl:= TslTiming.Create( ClassName+'.Morceaux_from_pool.sl');
     try
        for i:= 0 to poolTiming.slFiltre.Count-1
        do
          sl.AddObject( poolTiming.slFiltre[i], poolTiming.slFiltre.Objects[i]);
        poolTiming.TrierListe( sl);
        hMorceaux.Charge( sl);
     finally
            FreeAndNil( sl);
            end;
     Morceaux_Count:= poolTiming.slFiltre.Count;
     hMorceaux.To_Strings( cbMorceau.Items);
     cbMorceau_from_Curseur;
end;

procedure TfTiming_Preparation.cbMorceau_from_Curseur;
var
   i: Integer;
   Actif: Boolean;
begin
     i:= hMorceaux.Index_from_t( cOnde.Curseur / SecsPerDay);
     Actif:= i >= 0;
     cbMorceau .Enabled:= Actif;
     bPrecedent.Enabled:= Actif;
     bSuivant  .Enabled:= Actif and (i < hMorceaux.Count-1);

     if cbMorceau.DroppedDown //choix en cours
     then
         exit;
     if cbMorceau.ItemIndex <> i
     then
         cbMorceau.ItemIndex:= i;
end;

//comme un clic sur le titre du morceau dans la liste des timings
procedure TfTiming_Preparation.Va_a_Morceau( _i: Integer);
var
   bl, blPrecedent: TblTiming;
begin
     if (_i < 0) or (_i >= hMorceaux.Count)
     then
         exit;
     Timing_from_t( hMorceaux[_i].t * SecsPerDay, bl, blPrecedent);
     if nil = bl
     then
         exit;
     Va_au_Timing( bl);
end;

procedure TfTiming_Preparation.cbMorceauSelect(Sender: TObject);
begin
     Va_a_Morceau( cbMorceau.ItemIndex);
     Choix_fait;
end;

procedure TfTiming_Preparation.bPrecedentClick(Sender: TObject);
begin
     Va_a_Morceau( hMorceaux.Precedent_from_t( cOnde.Curseur / SecsPerDay));
end;

procedure TfTiming_Preparation.bSuivantClick(Sender: TObject);
begin
     Va_a_Morceau( hMorceaux.Index_from_t( cOnde.Curseur / SecsPerDay)+1);
end;

procedure TfTiming_Preparation.Charge_Fichier( _NomFichier: String);
var
   sError: String;
begin
     if not uhAudio_Bibliotheques_chargees( sError)
     then
         begin
         ShowMessage( sError);
         exit;
         end;

     hAudio.Arrete;
     Annule_Calcul;
     hAudio.NomFichier:= _NomFichier;
     lFichier.Caption:= _NomFichier+' : calcul de la forme d''onde...';
     Calcul:= TOnde_Calcul.Create( _NomFichier, @Calcul_Fin);
     tPosition.Enabled:= True;
end;

procedure TfTiming_Preparation.Ferme_Fichier;
begin
     hAudio.Arrete;
     hAudio.NomFichier:= '';
     Annule_Calcul;
     cOnde.Onde:= nil;
     FreeAndNil( Onde);
     Place_Curseur( 0);
     cOnde.Debut:= 0;
     sbOnde_from_cOnde;
     cOnde.Invalidate;
end;

procedure TfTiming_Preparation.Annule_Calcul;
begin
     if nil = Calcul
     then
         exit;
     Calcul.Terminate;
     Calcul.WaitFor;
     FreeAndNil( Calcul);
end;

procedure TfTiming_Preparation.Calcul_Fin( _Onde: TOnde; _sError: String);
begin
     cOnde.Onde:= nil;
     FreeAndNil( Onde);
     Onde:= _Onde;
     cOnde.Onde:= Onde;
     if '' <> _sError
     then
         ShowMessage( _sError);
     lFichier.Caption:= hAudio.NomFichier+' ('+Format_Temps( Onde.Duree)+')';
     sbOnde_from_cOnde;
     cOnde.Invalidate;
end;

procedure TfTiming_Preparation.bAjouter_TimingClick(Sender: TObject);
begin
     Ajoute_Timing( seTexte_id.Value, cOnde.Curseur);
end;

//nouveau timing du Texte _Texte_id au tick _t (secondes), sélectionné ensuite
procedure TfTiming_Preparation.Ajoute_Timing( _Texte_id: Integer; _t: Double);
var
   bl: TblTiming;
begin
     if nil = poolTexte.Get( _Texte_id)
     then
         begin
         ShowMessage( Format( 'Texte n°%d inconnu', [_Texte_id]));
         exit;
         end;

     bl:= poolTiming.Nouveau;
     if nil = bl
     then
         exit;
     bl.Texte_id:= _Texte_id;
     bl.t:= _t / SecsPerDay;
     bl.Save_to_database;

     if -1 = poolTiming.slFiltre.IndexOfObject( bl)
     then
         poolTiming.slFiltre.AddObject( bl.sCle, bl);
     poolTiming.TrierFiltre;
     dsbTiming.sl:= poolTiming.slFiltre;
     Textes_longs_Count:= -1; //classement à refaire
     Morceaux_from_pool;
     blCourant:= nil;         //fPlay sera rafraîchi par Suit_Timing
     Va_au_Timing( bl);
     cOnde.Invalidate;
     lTexte_Ajout_from_seTexte_id;
end;

//OnChange n'est pas toujours appelé quand Value est modifiée par programme
procedure TfTiming_Preparation.Propose_Texte( _Texte_id: Integer);
begin
     seTexte_id.Value:= _Texte_id;
     lTexte_Ajout_from_seTexte_id;
end;

//propose le Texte qui suit celui du timing courant
procedure TfTiming_Preparation.seTexte_id_from_Courant;
begin
     if nil = blCourant
     then
         exit;
     Propose_Texte( blCourant.Texte_id + 1);
end;

//aperçu du Texte à ajouter, avec les ticks où il est déjà
procedure TfTiming_Preparation.lTexte_Ajout_from_seTexte_id;
var
   blTexte: TblTexte;
  function Deja_present: String;
  var
     i: Integer;
     bl: TblTiming;
  begin
       Result:= '';
       for i:= 0 to poolTiming.slFiltre.Count-1
       do
         begin
         bl:= blTiming_from_sl( poolTiming.slFiltre, i);
         if (nil = bl) or (bl.Texte_id <> seTexte_id.Value)
         then
             continue;
         Result:= Result+' '+Format_Temps( bl.t * SecsPerDay);
         end;
       if '' <> Result
       then
           Result:= '   (déjà à'+Result+')';
  end;
begin
     blTexte:= poolTexte.Get( seTexte_id.Value);
     if nil = blTexte
     then
         lTexte_Ajout.Caption:= 'Texte inconnu'
     else
         lTexte_Ajout.Caption:= Trim( blTexte.Francais)+Deja_present;
end;

procedure TfTiming_Preparation.Lecture_Bascule;
var
   Depuis: Double;
begin
     if hAudio.En_lecture
     then
         begin
         hAudio.Arrete;
         exit;
         end;

     Depuis:= cOnde.Curseur;
     if cbCalage.Checked
     then
         begin
         //calage au clavier : on démarre 2 s avant l'attaque repérée
         tReference:= cOnde.Curseur;
         Depuis:= tReference - 2;
         if Depuis < 0
         then
             Depuis:= 0;
         end;
     if not hAudio.Joue( Depuis)
     then
         ShowMessage( hAudio.sError);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

procedure TfTiming_Preparation.Place_Curseur( _t: Double);
begin
     if _t < 0
     then
         _t:= 0;
     cOnde.Curseur:= _t;
     hAudio.Deplace( _t);
     lPosition_from_Curseur;
end;

procedure TfTiming_Preparation.lPosition_from_Curseur;
begin
     lPosition.Caption:= Format_Temps( cOnde.Curseur);
     cbMorceau_from_Curseur;
end;

procedure TfTiming_Preparation.tPositionTimer(Sender: TObject);
begin
     if hAudio.En_lecture
     then
         begin
         cOnde.Curseur:= hAudio.Position;
         cOnde.Suit_Curseur;
         aLecture.Caption:= 'Arrêt (Espace)';
         lCorrection_from_Correction;
         end
     else
         aLecture.Caption:= 'Lecture (Espace)';
     lPosition_from_Curseur;
     if not hPrise.En_cours and (Morceaux_Count <> poolTiming.slFiltre.Count)
     then
         Morceaux_from_pool; //timing supprimé dans la liste
     if not hPrise.En_cours
     then
         Suit_Timing
     else if not hAudio.En_lecture //fin du fichier
     then
         Arrete_Enregistrement;
     Quitte_Liste;
end;

//dernier timing dont le tick est atteint, et celui qui le précède
//(recherche linéaire : la liste peut être désordonnée après un déplacement de tick)
procedure TfTiming_Preparation.Timing_from_t( _t: Double; out _bl, _blPrecedent: TblTiming);
var
   i: Integer;
   bl: TblTiming;
begin
     _bl         := nil;
     _blPrecedent:= nil;
     for i:= 0 to poolTiming.slFiltre.Count-1
     do
       begin
       bl:= blTiming_from_sl( poolTiming.slFiltre, i);
       if (nil = bl) or (bl.t * SecsPerDay > _t)
       then
           continue;
       if (nil = _bl) or (bl.t > _bl.t)
       then
           begin
           _blPrecedent:= _bl;
           _bl:= bl;
           end
       else if (nil = _blPrecedent) or (bl.t > _blPrecedent.t)
       then
           _blPrecedent:= bl;
       end;
end;

procedure TfTiming_Preparation.Suit_Timing;
var
   bl, blPrecedent: TblTiming;
begin
     Timing_from_t( cOnde.Curseur, bl, blPrecedent);
     if bl = blCourant
     then
         exit;
     blCourant:= bl;
     fPlay._from( bl, blPrecedent);
     dsbTiming_from_Courant;
     if Assigned( bl)
     then
         dsbTexte_Place( poolTexte.slFiltre.IndexOfObject( bl.Texte_bl));
     seTexte_id_from_Courant;
end;

//corbeilles de la liste des timings
procedure TfTiming_Preparation.cbModifier_ListeChange(Sender: TObject);
begin
     dsbTiming._LectureSeule:= not cbModifier_Liste.Checked;
end;

procedure TfTiming_Preparation.aEnregistrerExecute(Sender: TObject);
begin
     if hPrise.En_cours
     then
         Arrete_Enregistrement
     else
         Demarre_Enregistrement;
end;

//lance l'écoute depuis le curseur, ou continue celle en cours
procedure TfTiming_Preparation.Demarre_Enregistrement;
var
   iTexte: Integer;
begin
     if '' = hAudio.NomFichier
     then
         begin
         ShowMessage( 'Indiquez d''abord le fichier audio par « Ouvrir audio... »');
         exit;
         end;
     cbCalage        .Checked:= False;
     cbModifier_Liste.Checked:= False;
     iTexte:= iTexte_attendu( cOnde.Curseur);
     if iTexte > 0
     then
         Dec( iTexte); //un cran de molette enregistre le texte attendu
     dsbTexte_Place( iTexte);
     if not hAudio.En_lecture
     then
         Lecture_Bascule;
     if not hAudio.En_lecture
     then
         exit;
     Touche_enfoncee:= False; //le relâchement a pu aller à une autre fenêtre
     hPrise.Demarre( cOnde.Curseur);
     _from_Enregistrement;
end;

procedure TfTiming_Preparation.Arrete_Enregistrement;
var
   Nb: Integer;
   Garde: Boolean;
begin
     hAudio.Arrete;
     cOnde.Curseur:= hAudio.Position;
     Nb:= hPrise.Arrete( cOnde.Curseur);
     Garde:= True;
     if Nb > 0
     then
         Garde
         :=
           mrYes
           =
           MessageDlg( Format( 'Remplacer les %d anciens temps de ce passage par les %d nouveaux ?'#13#10
                               +'Non : les nouveaux temps sont abandonnés.',
                               [Nb, hPrise.Count]),
                       mtConfirmation, [mbYes, mbNo], 0);
     hPrise.Termine( Garde);
     _from_Enregistrement;
     BringToFront; //TfTiming a pris le focus en relisant ses listes
     if bEnregistrer.CanFocus
     then
         bEnregistrer.SetFocus;
end;

procedure TfTiming_Preparation._from_Enregistrement;
var
   Libre: Boolean;
begin
     Libre:= not hPrise.En_cours;
     Fichier_Audio_Verrouille:= not Libre;
     if Libre
     then
         aEnregistrer.Caption:= 'Enregistrer'
     else
         aEnregistrer.Caption:= 'Arrêter la prise';
     bOuvrir        .Enabled:= Libre;
     cbFichier_Audio.Enabled:= Libre;
     bTick_ici      .Enabled:= Libre;
     bTexte_long    .Enabled:= Libre;
     cbCalage       .Enabled:= Libre;
     cbSmartphone   .Enabled:= Libre;
     pMorceau       .Enabled:= Libre;
     pAjout         .Enabled:= Libre;
     dsbTiming      .Enabled:= Libre;
     cOnde          .Enabled:= Libre;
end;

//clic ou molette dans la liste des textes
procedure TfTiming_Preparation.dsbTexteSelect(Sender: TObject);
var
   t: Double;
   blTexte: TblTexte;
begin
     t:= hAudio.Position; //avant tout traitement
     if Select_running
     then
         exit;
     if hPrise.En_cours
     then
         begin
         Enregistre( t);
         exit;
         end;
     dsbTexte.Get_bl( blTexte);
     if Assigned( blTexte)
     then
         Propose_Texte( blTexte.id);
end;

//timing du texte sélectionné. dsbTiming est mise à jour à l'arrêt :
//trop lent ici, les ticks seraient décalés
procedure TfTiming_Preparation.Enregistre( _t: Double);
var
   blTexte: TblTexte;
begin
     dsbTexte.Get_bl( blTexte);
     if nil = blTexte
     then
         exit;
     fPlay._from( hPrise.Ajoute( blTexte, _t), nil);
     dsbTexte_Centre;
     cOnde.Invalidate;
end;

//faux pour la répétition automatique d'une touche restée enfoncée
function TfTiming_Preparation.Premier_appui: Boolean;
begin
     Result:= not Touche_enfoncee;
     Touche_enfoncee:= True;
end;

procedure TfTiming_Preparation.Texte_suivant;
begin
     if (0 = hPrise.Count) and (0 = dsbTexte.Index) //tout premier texte de la liste
     then
         Enregistre( hAudio.Position)
     else if dsbTexte.Index < poolTexte.slFiltre.Count-1
     then
         dsbTexte.Index:= dsbTexte.Index + 1;
end;

//texte du prochain timing, sinon celui qui suit le dernier,
//sinon le premier du fichier audio
function TfTiming_Preparation.iTexte_attendu( _t: Double): Integer;
var
   i: Integer;
   bl, blSuivant, blAvant, blPrecedent: TblTiming;
   blFichier: TblFichier_Audio;
begin
     Result:= 0;
     blSuivant:= nil;
     for i:= 0 to poolTiming.slFiltre.Count-1
     do
       begin
       bl:= blTiming_from_sl( poolTiming.slFiltre, i);
       if (nil = bl) or (bl.t * SecsPerDay <= _t)
       then
           continue;
       if (nil = blSuivant) or (bl.t < blSuivant.t)
       then
           blSuivant:= bl;
       end;
     Timing_from_t( _t, blAvant, blPrecedent);
     blFichier:= Fichier_Audio_Courant;
     if Assigned( blSuivant)
     then
         Result:= poolTexte.slFiltre.IndexOfObject( blSuivant.Texte_bl)
     else if Assigned( blAvant)
     then
         Result:= poolTexte.slFiltre.IndexOfObject( blAvant.Texte_bl) + 1
     else if Assigned( blFichier)
     then
         Result:= poolTexte.slFiltre.IndexOfObject( poolTexte.Get( blFichier.Texte_id_debut));
end;

//les lignes ne lisent udkTexte_display_1_Field qu'à leur chargement
procedure TfTiming_Preparation.cbLangueSelect(Sender: TObject);
var
   i: Integer;
begin
     udkTexte_display_1_Field:= cbLangue.Text;
     i:= dsbTexte.Index;
     try
        Select_running:= True; //pour désactiver dsbTexteSelect
        dsbTexte.sl:= nil;
        dsbTexte.sl:= poolTexte.slFiltre;
     finally
            Select_running:= False;
            end;
     dsbTexte_Place( i);
     Choix_fait;
end;

procedure TfTiming_Preparation.dsbTexte_Place( _i: Integer);
begin
     if (_i < 0) or (_i >= poolTexte.slFiltre.Count)
     then
         exit;
     Place_Index( dsbTexte, _i);
end;

//sélection par programme : la ligne prend le focus, on le rend à qui l'avait
procedure TfTiming_Preparation.Place_Index( _dsb: TDockableScrollbox; _i: Integer);
var
   Focus: TWinControl;
begin
     Focus:= nil;
     if Active
     then
         Focus:= Screen.ActiveControl;
     try
        Select_running:= True; //pour désactiver dsbTexteSelect et dsbTimingSelect
        _dsb.Index:= _i;
     finally
            Select_running:= False;
            end;
     if Assigned( Focus) and Focus.CanFocus
     then
         Focus.SetFocus;
end;

procedure TfTiming_Preparation.dsbTexte_Centre;
var
   dk: TDockable;
begin
     try
        Select_running:= True; //pour désactiver dsbTexteSelect
        dsbTexte.Center_Index_Visible( dsbTexte.Index);
        dsbTexte.Get_Dockable( dsbTexte.iDockable_from_Index( dsbTexte.Index), dk);
        if Assigned( dk)
        then
            dk.Do_DockableScrollbox_Selection;
     finally
            Select_running:= False;
            end;
end;

procedure TfTiming_Preparation.FormClose( Sender: TObject; var CloseAction: TCloseAction);
begin
     if hPrise.En_cours
     then
         Arrete_Enregistrement;
end;

//saisie d'un n° de texte : Entrée et flèches restent à la zone de saisie
function TfTiming_Preparation.Saisie_en_cours: Boolean;
begin
     Result:= seTexte_id.Focused;
end;

//après un choix dans une liste déroulante : sous Linux, Espace la rouvrirait
//en plus de lancer la lecture. Elle peut reprendre le focus plusieurs fois
//après s'être refermée, on le lui enlève donc pendant une demi-seconde
procedure TfTiming_Preparation.Choix_fait;
begin
     Quitte_Liste_Count:= 500 div tPosition.Interval;
end;

procedure TfTiming_Preparation.Quitte_Liste;
begin
     if 0 = Quitte_Liste_Count
     then
         exit;
     Dec( Quitte_Liste_Count);
     if not (ActiveControl is TCustomComboBox)
     then
         exit;
     if TCustomComboBox( ActiveControl).DroppedDown or not bLecture.CanFocus
     then
         exit;
     bLecture.SetFocus;
end;

//une action désactivée laisse la touche au contrôle qui a le focus
procedure TfTiming_Preparation.aClavierUpdate( Sender: TObject);
var
   Prise: Boolean;
begin
     Prise:= hPrise.En_cours;
     if (Sender = aTexte_suivant) or (Sender = aTexte_precedent)
     then
         TAction( Sender).Enabled:= Prise
     else if Sender = aCale
     then
         aCale.Enabled:= cbCalage.Checked and hAudio.En_lecture and not Saisie_en_cours
     else
         TAction( Sender).Enabled:= not (Prise or Saisie_en_cours);
end;

procedure TfTiming_Preparation.aLectureExecute( Sender: TObject);
begin
     if hPrise.En_cours
     then
         Arrete_Enregistrement
     else
         Lecture_Bascule;
end;

procedure TfTiming_Preparation.aTick_iciExecute( Sender: TObject);
begin
     bTick_ici.Click;
end;

procedure TfTiming_Preparation.aGaucheExecute( Sender: TObject);
begin
     Place_Curseur( cOnde.Curseur - 0.01);
end;

procedure TfTiming_Preparation.aGauche_rapideExecute( Sender: TObject);
begin
     Place_Curseur( cOnde.Curseur - 0.1);
end;

procedure TfTiming_Preparation.aDroiteExecute( Sender: TObject);
begin
     Place_Curseur( cOnde.Curseur + 0.01);
end;

procedure TfTiming_Preparation.aDroite_rapideExecute( Sender: TObject);
begin
     Place_Curseur( cOnde.Curseur + 0.1);
end;

procedure TfTiming_Preparation.aCaleExecute( Sender: TObject);
begin
     Cale( tReference);
end;

procedure TfTiming_Preparation.aTexte_suivantExecute( Sender: TObject);
begin
     if Premier_appui
     then
         Texte_suivant;
end;

procedure TfTiming_Preparation.aTexte_precedentExecute( Sender: TObject);
begin
     if Premier_appui and (dsbTexte.Index > 0)
     then
         dsbTexte.Index:= dsbTexte.Index - 1;
end;

procedure TfTiming_Preparation.FormKeyUp( Sender: TObject; var Key: Word; Shift: TShiftState);
begin
     Touche_enfoncee:= False;

     //sous Linux le bouton qui a le focus est cliqué au relâchement de la touche,
     //même si une action a déjà traité l'appui
     if (VK_SPACE = Key) or (VK_RETURN = Key)
     then
         Key:= 0;
end;

procedure TfTiming_Preparation.dsbTiming_from_Courant;
begin
     if nil = blCourant
     then
         exit;
     Place_Index( dsbTiming, poolTiming.slFiltre.IndexOfObject( blCourant));
end;

procedure TfTiming_Preparation.cOndeClic( _t: Double);
begin
     if cbCalage.Checked and hAudio.En_lecture
     then
         Cale( _t)
     else
         Place_Curseur( _t);
end;

procedure TfTiming_Preparation.Cale( _t: Double);
begin
     hAudio.Cale( _t);
     Ecrit_Ajustement( hAudio.Ajustement);
     lCorrection_from_Correction;
     cbCalage.Checked:= False;
end;

procedure TfTiming_Preparation.lCorrection_from_Correction;
begin
     if hAudio.En_lecture
     then
         lCorrection.Caption:= Format( 'Latence : %.3f s (PortAudio %.3f + ajustement %.3f)',
                                       [hAudio.Correction, hAudio.Latence_PortAudio, hAudio.Ajustement])
     else
         lCorrection.Caption:= Format( 'Latence : PortAudio + ajustement %.3f s',
                                       [hAudio.Ajustement]);
end;

procedure TfTiming_Preparation.cOndeVue_Change( Sender: TObject);
begin
     sbOnde_from_cOnde;
end;

procedure TfTiming_Preparation.sbOnde_from_cOnde;
begin
     //unités de la barre de défilement : dixièmes de seconde
     sbOnde.Max        := Round( cOnde.Duree * 10) + 1;
     sbOnde.PageSize   := Round( cOnde.ClientWidth * cOnde.Echelle * 10);
     sbOnde.LargeChange:= sbOnde.PageSize;
     sbOnde.Position   := Round( cOnde.Debut * 10);
end;

procedure TfTiming_Preparation.sbOndeScroll( Sender: TObject;
                                             ScrollCode: TScrollCode;
                                             var ScrollPos: Integer
                                             );
begin
     cOnde.Debut:= ScrollPos / 10;
end;

procedure TfTiming_Preparation.seTexte_idChange(Sender: TObject);
begin
     lTexte_Ajout_from_seTexte_id;
end;

procedure TfTiming_Preparation.Modifie_Tick( _bl: TblTiming; _t: Double);
begin
     if nil = _bl
     then
         exit;
     if _t < 0
     then
         _t:= 0;
     _bl.t:= _t / SecsPerDay;
     _bl.Save_to_database;
     Morceaux_from_pool;
     dsbTiming.Invalidate;
     cOnde.Invalidate;
end;

procedure TfTiming_Preparation.cOndeTick_Deplace( _bl: TblTiming; _t: Double);
begin
     Modifie_Tick( _bl, _t);
end;

procedure TfTiming_Preparation.bTick_iciClick(Sender: TObject);
begin
     Modifie_Tick( cOnde.blSelection, cOnde.Curseur);
end;

procedure TfTiming_Preparation.cbSmartphoneChange(Sender: TObject);
begin
     fPlay_from_cbSmartphone;
     Ecrit_Smartphone( cbSmartphone.Checked);
end;

procedure TfTiming_Preparation.fPlay_from_cbSmartphone;
begin
     if cbSmartphone.Checked
     then
         fPlay.Format_affichage:= fpf_Smartphone
     else
         fPlay.Format_affichage:= fpf_Zoom;
end;

procedure TfTiming_Preparation.dsbTimingSelect(Sender: TObject);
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
     cOnde.blSelection:= bl;
     cOnde.Centre( bl.t * SecsPerDay);
     Place_Curseur( bl.t * SecsPerDay);
     if not fPlay.Visible
     then
         fPlay.Show;
end;

//cet évènement passe avant les raccourcis des actions de al : pendant une
//prise, les touches sans action sont ignorées
procedure TfTiming_Preparation.FormKeyDown( Sender: TObject; var Key: Word; Shift: TShiftState);
begin
     if hPrise.En_cours and not (Key in [VK_SPACE, VK_UP, VK_DOWN])
     then
         Key:= 0;
end;

//Configuration dans etc/_Configuration.ini, à côté de l'exécutable (uEXE_INI)
const
     inis_Preparation= 'Preparation';

function TfTiming_Preparation.Lit_Ajustement: Double;
begin
     Result:= EXE_INI.ReadFloat( inis_Preparation, 'Ajustement_latence', 0);
end;

procedure TfTiming_Preparation.Ecrit_Ajustement( _Ajustement: Double);
begin
     EXE_INI.WriteFloat( inis_Preparation, 'Ajustement_latence', _Ajustement);
end;

function TfTiming_Preparation.Lit_Smartphone: Boolean;
begin
     Result:= EXE_INI.ReadBool( inis_Preparation, 'Video_smartphone', False);
end;

procedure TfTiming_Preparation.Ecrit_Smartphone( _Smartphone: Boolean);
begin
     EXE_INI.WriteBool( inis_Preparation, 'Video_smartphone', _Smartphone);
end;

initialization
              Clean_Create ( FfTiming_Preparation, TfTiming_Preparation);
finalization
              Clean_Destroy( FfTiming_Preparation);
end.
