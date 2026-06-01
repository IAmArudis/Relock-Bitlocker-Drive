:: Created by: Shawn Brink
:: Created on: November 2, 2021
:: Tutorial: https://www.elevenforum.com/t/add-lock-drive-with-bitlocker-context-menu-in-windows-11.2746/


@echo off
manage-bde -lock %~d1 -ForceDismount
pause