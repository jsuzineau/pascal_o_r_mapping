unit uhFichier_Audio;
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

//Choix du fichier audio courant dans une liste déroulante (h pour Handler).
//Le choix est commun à toutes les fiches : il est porté par
//poolTiming.nFichier_Audio, qui filtre les timings, et gardé dans l'ini.

interface

uses
    uEXE_INI,
    ublFichier_Audio,
    upoolFichier_Audio,
    upoolTiming,
 Classes, SysUtils, StdCtrls;

type

 { ThFichier_Audio }

 ThFichier_Audio
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create( _cb: TComboBox);
    destructor Destroy; override;
  //Liste déroulante
  private
    cb: TComboBox;
    procedure cbSelect( Sender: TObject);
  public
    procedure _from_pool;
  //Notifications
  private
    n: Integer; //dernier fichier audio notifié
    Libere: Boolean;
    procedure Vide_Avant;
    procedure Filtre_Change;
  public
    OnLibere: TNotifyEvent; //les timings courants vont être détruits
    OnChange: TNotifyEvent; //autre fichier audio, ou timings effacés
  end;

var
   Fichier_Audio_Verrouille: Boolean= False; //enregistrement en cours, pas de changement

procedure Fichier_Audio_Initialise;
procedure Fichier_Audio_Choisit( _bl: TblFichier_Audio);
function  Fichier_Audio_Courant: TblFichier_Audio;

//chemin complet sur ce poste
function  Fichier_Audio_Chemin( _bl: TblFichier_Audio): String;
procedure Fichier_Audio_Ecrit_Chemin( _bl: TblFichier_Audio; _Chemin: String);

implementation

const
     inis_Fichier_Audio= 'Fichier_Audio';

procedure Fichier_Audio_Initialise;
var
   bl: TblFichier_Audio;
begin
     poolFichier_Audio.ToutCharger;
     bl:= poolFichier_Audio.Get( EXE_INI.ReadInteger( inis_Options, 'nFichier_Audio', 1));
     if nil = bl
     then
         bl:= blFichier_Audio_from_sl( poolFichier_Audio.slFiltre, 0);
     if Assigned( bl)
     then
         poolTiming.nFichier_Audio:= bl.id;
end;

procedure Fichier_Audio_Choisit( _bl: TblFichier_Audio);
begin
     if nil = _bl
     then
         exit;
     EXE_INI.WriteInteger( inis_Options, 'nFichier_Audio', _bl.id);
     poolTiming.nFichier_Audio:= _bl.id;
end;

function Fichier_Audio_Courant: TblFichier_Audio;
begin
     Result:= poolFichier_Audio.Get( poolTiming.nFichier_Audio);
end;

//répertoire du dernier fichier ouvert par les versions précédentes,
//sinon le répertoire de musique de l'utilisateur
function Repertoire_par_defaut: String;
begin
     Result:= ExtractFilePath( EXE_INI.ReadString( 'Preparation', 'Fichier_audio', ''));
     if '' <> Result
     then
         exit;
     Result:= GetUserDir+'Musique'+PathDelim;
     if not DirectoryExists( Result)
     then
         Result:= GetUserDir+'Music'+PathDelim;
end;

function Fichier_Audio_Chemin( _bl: TblFichier_Audio): String;
begin
     Result:= '';
     if nil = _bl
     then
         exit;
     Result:= EXE_INI.ReadString( inis_Fichier_Audio, IntToStr( _bl.id), '');
     if '' = Result
     then
         Result:= Repertoire_par_defaut+_bl.NomFichier;
end;

procedure Fichier_Audio_Ecrit_Chemin( _bl: TblFichier_Audio; _Chemin: String);
begin
     EXE_INI.WriteString( inis_Fichier_Audio, IntToStr( _bl.id), _Chemin);
end;

{ ThFichier_Audio }

constructor ThFichier_Audio.Create( _cb: TComboBox);
begin
     inherited Create;
     cb:= _cb;
     cb.OnSelect:= @cbSelect;
     n:= poolTiming.nFichier_Audio;
     Libere:= False;
     OnLibere:= nil;
     OnChange:= nil;
     poolTiming.pVide_Avant  .Abonne( Self, @Vide_Avant   );
     poolTiming.pFiltreChange.Abonne( Self, @Filtre_Change);
end;

destructor ThFichier_Audio.Destroy;
begin
     poolTiming.pVide_Avant  .Desabonne( Self, @Vide_Avant   );
     poolTiming.pFiltreChange.Desabonne( Self, @Filtre_Change);
     inherited;
end;

procedure ThFichier_Audio._from_pool;
var
   i: Integer;
   bl: TblFichier_Audio;
begin
     n:= poolTiming.nFichier_Audio;
     cb.Items.Clear;
     for i:= 0 to poolFichier_Audio.slFiltre.Count-1
     do
       begin
       bl:= blFichier_Audio_from_sl( poolFichier_Audio.slFiltre, i);
       if nil = bl
       then
           continue;
       cb.Items.AddObject( bl.Libelle, bl);
       if bl.id = n
       then
           cb.ItemIndex:= cb.Items.Count-1;
       end;
end;

procedure ThFichier_Audio.cbSelect( Sender: TObject);
begin
     if -1 = cb.ItemIndex
     then
         exit;
     Fichier_Audio_Choisit( cb.Items.Objects[ cb.ItemIndex] as TblFichier_Audio);
end;

procedure ThFichier_Audio.Vide_Avant;
begin
     Libere:= True;
     if Assigned( OnLibere)
     then
         OnLibere( Self);
end;

procedure ThFichier_Audio.Filtre_Change;
begin
     if (n = poolTiming.nFichier_Audio) and not Libere
     then
         exit;
     Libere:= False;
     _from_pool;
     if Assigned( OnChange)
     then
         OnChange( Self);
end;

end.
