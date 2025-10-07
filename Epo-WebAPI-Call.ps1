#########################.\Epo-WebAPI-Call.ps1 -url "https://eposerver:8443" -user "admin" -pass "P@ssw0rd" -tagname "migrasi" -filepath "C:\Users\Administrator.ENIDLAB\Documents\endpointlist\sample_data.txt"
param([string] $url,
[string] $user,
[string] $pass,
[string] $tagname,
[string] $filepath)


Write-Host ''
Write-Host '#########################'
Write-Host '#' (Get-Date) '#'
Write-Host '#########################'
Write-Host ''


#$person = New-Object -TypeName PSCustomObject
$EndpointStatus =  @()

#$BASE_URL="https://eposerver:8443/remote/core.help"
#GLOBAL VARIABLE
$code= @"
        using System.Net;
        using System.Security.Cryptography.X509Certificates;
        public class TrustAllCertsPolicy : ICertificatePolicy {
            public bool CheckValidationResult(ServicePoint srvPoint, X509Certificate certificate, WebRequest request, int certificateProblem) {
                return true;
            }
        }
"@
Add-Type -TypeDefinition $code -Language CSharp
[System.Net.ServicePointManager]::CertificatePolicy = New-Object TrustAllCertsPolicy


$BASE_URL= $url+"/remote/"
$URL_FORMAT=":output=json"
$tagid=0

$pwd = ConvertTo-SecureString $pass -AsPlainText -Force
$cred = New-Object Management.Automation.PsCredential ($user,$pwd)







############
# FUNCTION #
############

function Get-json-format{param([string] $string_input)
$string_input=$string_input -replace 'OK:',""
return $string_input
}

function Get-Tags{
#Write-Host $tagname
$URL=$BASE_URL+"system.findTag?:output=json&searchText="+$tagname
Write-host $URL
$r=Invoke-RestMethod -Uri $URL -Credential $cred
#$r
$rjson=Get-json-format($r)

$rjson=$rjson|ConvertFrom-Json
#$rjson.count 


if ($rjson.count -gt 1){
Write-host "We found that there are " $rjson.count "Tag Name, Please chose one of them : "

for ($n=0; $n -lt $rjson.count; $n++){
$num=($n + 1)

Write-host $num'.' $rjson[$n].tagName
}
write-host ""
write-Host "We found there are multi tagname contains $tagname, "
$input =Read-Host "Please chose the tag name by enter the number "
$input=$input - 1

#$request_Tag=
#$rjson[($input -= 1)].tagId
#$rjson[($input -= 1)].tagName
$request_Tag="{tagid:'"+$rjson[$input].tagId+"',tagname:'"+$rjson[$input].tagName+"'}"



}elseif ($rjson.count -eq 1){


$request_Tag="{tagid:'"+$rjson[0].tagId+"',tagname:'"+$rjson[0].tagName+"'}"



}else{
write-host "TagID No Found"
write-host "Exit"
exit

}
return $request_Tag
}




####################FUNCTION CHECK-SYSTEMNAME
function Check-SystemName{param([string] $systemname)

$URL=$BASE_URL+"system.find?:output=json&searchText="+$systemname
$r=Invoke-RestMethod -Uri $URL -Credential $cred
$rjson=Get-json-format($r)
$robject=$rjson|ConvertFrom-Json



if ($robject.count -eq 1){
Write-host "Hostname [$systemname] Is Found"

}else{
write-host "Could Not Found [$systemname] In The System Tree"

}
return $rjson
}

function Apply-Tagging {param([string] $systemname)

$URL=$BASE_URL+"system.applyTag"
$BODY_PARAM="names=$systemname&tagID=$tag_id"

#Write-Host $BODY_PARAM
$r=Invoke-RestMethod -Uri $URL -Credential $cred -Method Post -Body $BODY_PARAM

$rjson=Get-json-format($r)
$robject=$rjson|ConvertFrom-Json



if ($robject.count -eq 1){
Write-host "Successed Apply Tagging to [$hostname]"

}else{
Write-host "Failed Apply Tagging to [$hostname]"
}
return $rjson
}



###########
#FIND TAGS#
###########
Write-Host "Checking Tag Name $tagname"
$tag=Get-Tags
$tg=$tag|Convertfrom-json
$tag_id=$tg.tagid
$tag_name=$tg.tagname
Write-Host "Tag Name [$tag_name] is using TagID [$tag_id]"   

##########
#FIND EPO#
##########
$endpointlist=Get-Content -Path $filepath
foreach ($hostname in $endpointlist){
Write-Host ""
$result=Check-SystemName($hostname)
$result=$result|ConvertFrom-Json
if ($result.count -eq 1){
Write-host "Applying Tag Name [$tag_name] to system [$hostname]"
$rs=Apply-Tagging($hostname)
}


#$hostname+"|"+$result.count
$endpointlist += New-Object -TypeName psobject -Property @{System_Name=$hostname; Status=$result.count}

}
write-host ""
$customObject=$endpointlist | Select-Object *, @{Status=1}
$customObject
$endpointlist.Status
