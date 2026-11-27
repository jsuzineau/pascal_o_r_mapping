unit uhAudio;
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

//Lecture d'un fichier audio avec uos (PortAudio + libmpg123).
//Windows : LibPortaudio-64.dll et LibMpg123-64.dll à côté de l'exécutable
//          (copiées depuis uos/examples/lib/Windows/64bit).
//Linux   : bibliothèques système, paquets libportaudio2 et libmpg123-0.

interface

uses
    uos,
    uos_flat,
    uos_portaudio,
 Classes, SysUtils, ctypes;

type

 { ThAudio }

 ThAudio
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Erreur
  public
    sError: String;
  //Fichier
  public
    NomFichier: String;
  //Lecture
  private
    iEntree: cint32;
    FEn_lecture: Boolean;
    FPosition: Double;
    procedure Lecture_Fin;
  public
    property En_lecture: Boolean read FEn_lecture;
    function Joue( _Depuis: Double): Boolean;
    procedure Arrete;
    procedure Deplace( _Position: Double);
    function  Position: Double;
  //Correction de latence
  //uos donne la position décodée, en avance sur le son entendu
  //de la latence de sortie : Position = position décodée - Correction
  //Correction = latence annoncée par PortAudio + Ajustement (réglé à l'oreille)
  public
    Ajustement: Double; //secondes
    function  Latence_PortAudio: Double;
    function  Correction: Double;
    function  Position_decodee: Double;
    procedure Cale( _Position_entendue: Double);
  end;

function uhAudio_Bibliotheques_chargees( out _sError: String): Boolean;

implementation

const
     Lecteur= 0; //index du player uos
     //taille des blocs décodés : la position avance par blocs,
     //1024 échantillons à 44100 Hz = 23 ms (défaut uos : 8192 = 186 ms)
     Frames_par_bloc= 1024;

var
   Bibliotheques_chargees: Boolean= False;

function uhAudio_Bibliotheques_chargees( out _sError: String): Boolean;
var
   PortAudio, Mpg123: String;
begin
     _sError:= '';
     Result:= Bibliotheques_chargees;
     if Result
     then
         exit;

     {$IFDEF WINDOWS}
     PortAudio:= ExtractFilePath( ParamStr( 0))+'LibPortaudio-64.dll';
     Mpg123   := ExtractFilePath( ParamStr( 0))+'LibMpg123-64.dll';
     {$ELSE}
     PortAudio:= 'system';
     Mpg123   := 'system';
     {$ENDIF}
     Bibliotheques_chargees:= 0 = uos_LoadLib( PChar( PortAudio), nil, PChar( Mpg123), nil, nil, nil);
     Result:= Bibliotheques_chargees;
     if not Result
     then
         _sError:= 'Chargement impossible de PortAudio ('+PortAudio+') ou de mpg123 ('+Mpg123+')';
end;

{ ThAudio }

constructor ThAudio.Create;
begin
     inherited Create;
     sError:= '';
     NomFichier:= '';
     iEntree:= -1;
     FEn_lecture:= False;
     FPosition:= 0;
     Ajustement:= 0;
end;

destructor ThAudio.Destroy;
begin
     Arrete;
     inherited;
end;

function ThAudio.Joue( _Depuis: Double): Boolean;
begin
     Result:= False;
     if not uhAudio_Bibliotheques_chargees( sError)
     then
         exit;

     if FEn_lecture
     then
         begin
         Deplace( _Depuis);
         exit( True);
         end;

     if not uos_CreatePlayer( Lecteur)
     then
         begin
         sError:= 'uos_CreatePlayer impossible';
         exit;
         end;
     iEntree:= uos_AddFromFile( Lecteur, PChar( NomFichier), -1, -1, Frames_par_bloc);
     if iEntree < 0
     then
         begin
         sError:= 'Ouverture impossible: '+NomFichier;
         exit;
         end;
     uos_AddIntoDevOut( Lecteur, -1, -1, uos_InputGetSampleRate( Lecteur, iEntree), -1, -1, Frames_par_bloc, -1);
     uos_InputSetPositionEnable( Lecteur, iEntree, 1);
     uos_InputSeekSeconds      ( Lecteur, iEntree, _Depuis);
     uos_EndProc( Lecteur, @Lecture_Fin);
     FPosition:= _Depuis;
     uos_Play( Lecteur);
     FEn_lecture:= True;
     Result:= True;
end;

procedure ThAudio.Lecture_Fin;
begin
     FEn_lecture:= False;
end;

procedure ThAudio.Arrete;
begin
     if not FEn_lecture
     then
         exit;
     FPosition:= Position;
     FEn_lecture:= False;
     uos_Stop( Lecteur);
end;

procedure ThAudio.Deplace( _Position: Double);
begin
     if _Position < 0
     then
         _Position:= 0;
     FPosition:= _Position;
     if FEn_lecture
     then
         uos_InputSeekSeconds( Lecteur, iEntree, _Position);
end;

function ThAudio.Position_decodee: Double;
begin
     if FEn_lecture
     then
         Result:= uos_InputPositionSeconds( Lecteur, iEntree)
     else
         Result:= FPosition + Correction;
end;

function ThAudio.Position: Double;
begin
     if not FEn_lecture
     then
         exit( FPosition);

     Result:= Position_decodee - Correction;
     if Result < FPosition
     then
         Result:= FPosition; //au démarrage, tant que la latence n'est pas écoulée
end;

//latence de sortie annoncée par PortAudio pour le flux en cours, 0 si inconnue
function ThAudio.Latence_PortAudio: Double;
var
   Info: PPaStreamInfo;
begin
     Result:= 0;
     if not FEn_lecture
     then
         exit;
     if Length( uosPlayers[Lecteur].StreamOut) = 0
     then
         exit;
     Info:= Pa_GetStreamInfo( uosPlayers[Lecteur].StreamOut[0].Data.HandleSt);
     if Assigned( Info)
     then
         Result:= Info^.outputLatency;
end;

function ThAudio.Correction: Double;
begin
     Result:= Latence_PortAudio + Ajustement;
end;

procedure ThAudio.Cale( _Position_entendue: Double);
begin
     Ajustement:= Position_decodee - _Position_entendue - Latence_PortAudio;
end;

initialization
finalization
              if Bibliotheques_chargees
              then
                  uos_free;
end.
