unit uMise_a_jour_Base;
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

//Ajoute à une base existante la table Fichier_Audio et le champ
//Timing.nFichier_Audio, après avoir copié le fichier de la base.
//Les timings existants sont rattachés au fichier audio n°1.

interface

uses
    uSGBD,
    uSQLite3,
    udmDatabase,
 Classes, SysUtils, FileUtil;

procedure Mise_a_jour_Base;

implementation

procedure SQL( _Commande: String);
begin
     dmDatabase.jsDataConnexion.DoCommande( _Commande);
end;

function Table_existe( _Table: String): Boolean;
var
   sl: TStringList;
begin
     sl:= TStringList.Create;
     try
        dmDatabase.jsDataConnexion.GetTableNames( sl);
        Result:= -1 <> sl.IndexOf( _Table);
     finally
            FreeAndNil( sl);
            end;
end;

function Champ_existe( _Table, _Champ: String): Boolean;
var
   sl: TStringList;
begin
     sl:= TStringList.Create;
     try
        dmDatabase.jsDataConnexion.GetFieldNames( _Table, sl);
        Result:= -1 <> sl.IndexOf( _Champ);
     finally
            FreeAndNil( sl);
            end;
end;

procedure Sauvegarde;
var
   Base, Copie: String;
begin
     Base:= (dmDatabase.jsDataConnexion as TSQLite3).DataBase;
     Copie:= ChangeFileExt( Base, '')+'_avant_Fichier_Audio'+ExtractFileExt( Base);
     if FileExists( Copie)
     then
         exit;
     if not CopyFile( Base, Copie)
     then
         raise Exception.Create( 'Mise à jour de la base annulée, copie impossible vers '+Copie);
end;

procedure Cree_Fichier_Audio;
  procedure Ajoute( _id: Integer; _Libelle, _NomFichier: String; _Texte_id_debut: Integer);
  begin
       SQL( Format( 'insert into Fichier_Audio (id, Libelle, NomFichier, Texte_id_debut)'
                    +' values (%d, %s, %s, %d)',
                    [_id, QuotedStr( _Libelle), QuotedStr( _NomFichier), _Texte_id_debut]));
  end;
begin
     SQL(  'CREATE TABLE Fichier_Audio ('
          +' id INTEGER PRIMARY KEY AUTOINCREMENT,'
          +' Libelle TEXT,'
          +' NomFichier TEXT,'
          +' Texte_id_debut INTEGER NOT NULL DEFAULT 1)');
     Ajoute( 1, 'Paneurythmie (chorale)', 'Paneur chorale1_12sec.mp3', 1);
     Ajoute( 2, 'Rayons de Soleil et Pentagramme (Bialo Bratstvo)', 'Rayons_de_Soleil_et_Pentagramme_Bialo_Bratstvo.mp3', 348);
     Ajoute( 3, 'Paneurythmie (Gilles Hainault)', 'Paneurythmie_Gilles_Hainault_avec_Beauté_chantée.mp3', 1);
end;

procedure Mise_a_jour_Base;
var
   Manque_Table, Manque_Champ: Boolean;
begin
     if sgbd_SQLite3 <> SGBD
     then
         exit;
     Manque_Table:= not Table_existe( 'Fichier_Audio');
     Manque_Champ:= not Champ_existe( 'Timing', 'nFichier_Audio');
     if not (Manque_Table or Manque_Champ)
     then
         exit;

     Sauvegarde;
     if Manque_Table
     then
         Cree_Fichier_Audio;
     if Manque_Champ
     then
         SQL( 'ALTER TABLE Timing ADD COLUMN nFichier_Audio INTEGER NOT NULL DEFAULT 1');
end;

end.
