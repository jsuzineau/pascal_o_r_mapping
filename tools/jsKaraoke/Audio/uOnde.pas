unit uOnde;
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

//Enveloppe d'un fichier MP3 pour l'affichage de la forme d'onde :
//un niveau (pic absolu, de 0 à 1) toutes les Onde_Pas secondes.
//Le décodage est fait par libmpg123 (binding uos_mpg123) dans un thread,
//la bibliothèque doit avoir été chargée avant (voir uhAudio).

interface

uses
    uos_mpg123,
 Classes, SysUtils, ctypes;

const
     Onde_Pas= 0.01; //secondes par niveau

type
 TOnde_Niveaux= array of Single;

 { TOnde }

 TOnde
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
  //Niveaux
  public
    Niveaux: TOnde_Niveaux;
    Nb: Integer; //nombre de niveaux valides dans Niveaux
    procedure Ajoute( _Niveau: Single);
    function Duree: Double;
    function Niveau_Max( _Debut, _Fin: Double): Single;
  end;

 TOnde_Calcul_Fin_Event= procedure( _Onde: TOnde; _sError: String) of object;

 { TOnde_Calcul }

 TOnde_Calcul
 =
  class( TThread)
  //Gestion du cycle de vie
  public
    constructor Create( _NomFichier: String; _OnFin: TOnde_Calcul_Fin_Event);
  //Exécution
  protected
    procedure Execute; override;
  //Paramètres
  private
    NomFichier: String;
    OnFin: TOnde_Calcul_Fin_Event;
  //Décodage
  private
    mh: Tmpg123_handle;
    Taille_bloc: Integer;
    function Ouvre: Boolean;
    procedure Lit;
    procedure Ferme;
  //Résultat
  private
    Onde: TOnde;
    sError: String;
    procedure Do_OnFin;
  end;

implementation

const
     MPG123_MONO= 1;

{ TOnde }

constructor TOnde.Create;
begin
     inherited Create;
     SetLength( Niveaux, 0);
     Nb:= 0;
end;

procedure TOnde.Ajoute( _Niveau: Single);
begin
     if Nb >= Length( Niveaux)
     then
         SetLength( Niveaux, 2*Length( Niveaux) + 4096);
     Niveaux[Nb]:= _Niveau;
     Inc( Nb);
end;

function TOnde.Duree: Double;
begin
     Result:= Nb * Onde_Pas;
end;

function TOnde.Niveau_Max( _Debut, _Fin: Double): Single;
var
   i, iDebut, iFin: Integer;
begin
     Result:= 0;
     iDebut:= Trunc( _Debut / Onde_Pas);
     iFin  := Trunc( _Fin   / Onde_Pas);
     if iDebut < 0
     then
         iDebut:= 0;
     if iFin >= Nb
     then
         iFin:= Nb-1;
     for i:= iDebut to iFin
     do
       if Niveaux[i] > Result
       then
           Result:= Niveaux[i];
end;

{ TOnde_Calcul }

constructor TOnde_Calcul.Create( _NomFichier: String; _OnFin: TOnde_Calcul_Fin_Event);
begin
     NomFichier:= _NomFichier;
     OnFin     := _OnFin;
     mh:= nil;
     Onde:= nil;
     sError:= '';
     FreeOnTerminate:= False;
     inherited Create( False);
end;

function TOnde_Calcul.Ouvre: Boolean;
var
   Erreur: Integer;
   Rate: cardinal;
   Channels, Encoding: Integer;
begin
     Result:= False;
     if not mp_IsLoaded
     then
         begin
         sError:= 'libmpg123 non chargée';
         exit;
         end;
     Erreur:= 0;
     mh:= mpg123_new( nil, Erreur);
     if nil = mh
     then
         begin
         sError:= 'mpg123_new: erreur '+IntToStr( Erreur);
         exit;
         end;
     if MPG123_OK <> mpg123_open( mh, PChar( NomFichier))
     then
         begin
         sError:= 'Impossible d''ouvrir '+NomFichier;
         exit;
         end;
     mpg123_getformat( mh, Rate, Channels, Encoding);
     //on force une sortie mono 16 bits, mpg123 mixe les canaux
     mpg123_format_none( mh);
     mpg123_format( mh, Rate, MPG123_MONO, MPG123_ENC_SIGNED_16);
     Taille_bloc:= Round( Rate * Onde_Pas);
     Result:= Taille_bloc > 0;
end;

procedure TOnde_Calcul.Lit;
var
   Buffer: array[0..8191] of SmallInt;
   Fait: size_t;
   Retour: Integer;
   i: Integer;
   Echantillon: Integer;
   Pic: Integer;
   Compteur: Integer;
begin
     Pic:= 0;
     Compteur:= 0;
     repeat
           Fait:= 0;
           Retour:= mpg123_read( mh, pcfloat( @Buffer[0]), SizeOf( Buffer), Fait);
           for i:= 0 to Integer( Fait div SizeOf( SmallInt)) - 1
           do
             begin
             Echantillon:= Abs( Buffer[i]);
             if Echantillon > Pic
             then
                 Pic:= Echantillon;
             Inc( Compteur);
             if Compteur >= Taille_bloc
             then
                 begin
                 Onde.Ajoute( Pic / 32768);
                 Pic:= 0;
                 Compteur:= 0;
                 end;
             end;
     until Terminated
           or ((Retour <> MPG123_OK) and (Retour <> MPG123_NEW_FORMAT));
     if Compteur > 0
     then
         Onde.Ajoute( Pic / 32768);
end;

procedure TOnde_Calcul.Ferme;
begin
     if nil = mh
     then
         exit;
     mpg123_close ( mh);
     mpg123_delete( mh);
     mh:= nil;
end;

procedure TOnde_Calcul.Execute;
begin
     Onde:= TOnde.Create;
     try
        if Ouvre
        then
            Lit;
     finally
            Ferme;
            end;
     Synchronize( @Do_OnFin);
end;

procedure TOnde_Calcul.Do_OnFin;
begin
     if Terminated or not Assigned( OnFin)
     then
         begin
         FreeAndNil( Onde);
         exit;
         end;
     OnFin( Onde, sError); //le destinataire devient propriétaire de Onde
     Onde:= nil;
end;

end.
