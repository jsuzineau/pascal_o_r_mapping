unit upoolFichier_Audio;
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
    uBatpro_StringList,
    uPool,

    ublFichier_Audio,
    uhfFichier_Audio,
    SysUtils, Classes, DB, SqlDB;

type

 { TpoolFichier_Audio }

 TpoolFichier_Audio
 =
  class( TPool)
    procedure DataModuleCreate(Sender: TObject); override;
  //Accés général
  public
    function Get( _id: Integer): TblFichier_Audio;
    function Get_by_NomFichier( _NomFichier: String): TblFichier_Audio;
  //Nouveau
  public
    function Nouveau: TblFichier_Audio;
  //Accés par clé
  protected
    procedure To_Params( _Params: TParams); override;
  end;

function poolFichier_Audio: TpoolFichier_Audio;

implementation

var
   FpoolFichier_Audio: TpoolFichier_Audio;

function poolFichier_Audio: TpoolFichier_Audio;
begin
     TPool.class_Get( Result, FpoolFichier_Audio, TpoolFichier_Audio);
end;

{ TpoolFichier_Audio }

procedure TpoolFichier_Audio.DataModuleCreate(Sender: TObject);
begin
     NomTable:= 'Fichier_Audio';
     Classe_Elements:= TblFichier_Audio;
     Classe_Filtre:= ThfFichier_Audio;

     inherited;
end;

function TpoolFichier_Audio.Get( _id: Integer): TblFichier_Audio;
begin
     Get_Interne_from_id( _id, Result);
end;

function TpoolFichier_Audio.Get_by_NomFichier( _NomFichier: String): TblFichier_Audio;
var
   i: Integer;
begin
     for i:= 0 to slFiltre.Count-1
     do
       begin
       Result:= blFichier_Audio_from_sl( slFiltre, i);
       if Assigned( Result) and (Result.NomFichier = _NomFichier)
       then
           exit;
       end;
     Result:= nil;
end;

function TpoolFichier_Audio.Nouveau: TblFichier_Audio;
begin
     Nouveau_Base( Result);
end;

procedure TpoolFichier_Audio.To_Params( _Params: TParams);
begin
end;

initialization
finalization
              TPool.class_Destroy( FpoolFichier_Audio);
end.
