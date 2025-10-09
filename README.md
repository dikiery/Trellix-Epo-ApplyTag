
## Prerequisites

This is an example of how to list things you need to use the software and how to install them.
1. Download Epo-WebAPI-Call.ps1
2. Connection to epo server
3. Credential Of EPO with Admin Role
4. Tag Name
5. Text File that contains of System Name
   
## Usage
This is an example of how to list things you need to use the software and how to install them.

* Sript Command
  ```sh
  .\Epo-WebAPI-Call.ps1 -url "https://eposerver:8443" -user "admin" -pass "P@ssw0rd" -tagname "migrasi" -filepath ".\sample_data.txt"
  ```

Parameter :
1. url
2. user
3. pass
4. tagname
5. filepath



## Output

* Summary Output Result
```sh
   Endpoint Found = 16
   Endpoint Not Found = 8
   Endpoint Succeed Apply Tag = 2
   Endpoint Failed Apply Tag = 22
```

* CSV Format Output
```sh
   "SystemName","SystemTreeStatus","ApplyTagStatus","Tags","GroupID"
   "EPOSERVER","1","1","BitLocker Deploy Test, BitLocker Deploy Test1, MIGRASI-10052025","3"
   "ADSVR","1","1","BitLocker Deploy Test, BitLocker Deploy Test1, MIGRASI-10052025","6"
   "DLPPP","0","0","-","0"
```
1. SystemName
2. SystemTreeStatus
   * value 1 means system name is found
   * value 0 means system name is not found
3. ApplyTagStatus
   * value 1 means susscessfully aplly tag to system name
   * value 0 means failed aplly tag to system name , mostly it because the tagging already applied
4. Tags
   * the tagging list already applied  
5. GroupID
   * Group that assigned to system



