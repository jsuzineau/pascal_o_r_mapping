unit ublFichier_Audio;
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

interface

uses
    u_sys_,
    uBatpro_StringList,

    uBatpro_Element,
    uBatpro_Ligne,

    udmDatabase,
    ujsDataContexte,
    upool_Ancetre_Ancetre,

    SysUtils, Classes;

type

 { TblFichier_Audio }

 TblFichier_Audio
 =
  class( TBatpro_Ligne)
  //Gestion du cycle de vie
  public
    constructor Create( _sl: TBatpro_StringList; _jsdc: TjsDataContexte; _pool: Tpool_Ancetre_Ancetre); override;
  //champs persistants
  public
    Libelle       : String;
    NomFichier    : String;  //sans le répertoire, propre à chaque poste
    Texte_id_debut: Integer; //premier Texte chanté dans ce fichier
  //Gestion de la clé
  public
    function sCle: String; override;
  end;

function blFichier_Audio_from_sl( sl: TBatpro_StringList; Index: Integer): TblFichier_Audio;

implementation

function blFichier_Audio_from_sl( sl: TBatpro_StringList; Index: Integer): TblFichier_Audio;
begin
     _Classe_from_sl( Result, TblFichier_Audio, sl, Index);
end;

{ TblFichier_Audio }

constructor TblFichier_Audio.Create( _sl: TBatpro_StringList; _jsdc: TjsDataContexte; _pool: Tpool_Ancetre_Ancetre);
var
   CP: IblG_BECP;
begin
     CP:= Init_ClassParams;
     if Assigned( CP)
     then
         begin
         CP.Libelle:= 'Fichier_Audio';
         CP.Font.Name:= sys_Times_New_Roman;
         CP.Font.Size:= 12;
         end;

     inherited;

     Champs.ChampDefinitions.NomTable:= 'Fichier_Audio';

     //champs persistants
     cLibelle:= Champs.String_from_String( Libelle, 'Libelle');
     Champs.String_from_String  ( NomFichier    , 'NomFichier'    );
     Champs.Integer_from_Integer( Texte_id_debut, 'Texte_id_debut');
end;

function TblFichier_Audio.sCle: String;
begin
     Result:= sCle_ID;
end;

end.
