# Architecture

## AWS network and hosts

```mermaid
flowchart TB
    Admin["Admin PC<br/>(var.admin_cidr)"]

    subgraph AWS["AWS Region: ap-northeast-1 (profile: var.aws_profile)"]
        subgraph VPC["VPC: lab-3tier-vpc (10.0.0.0/16)"]
            IGW["Internet Gateway<br/>(lab-3tier-igw)"]
            R53["Route 53 Private Hosted Zone<br/>(lab.local)<br/>web.lab.local → 10.0.1.10<br/>app.lab.local → 10.0.2.10<br/>db.lab.local → 10.0.2.20"]

            subgraph PubSub["Public Subnet: lab-3tier-public (10.0.1.0/24)"]
                NAT["NAT Gateway<br/>(lab-3tier-nat + EIP)"]
                subgraph WebSG["SG: lab-3tier-web-sg"]
                    Web["EC2: web.lab.local<br/>Rocky Linux 9 (t3.micro)<br/>Private IP: 10.0.1.10<br/>Elastic IP"]
                end
            end

            subgraph PrivSub["Private Subnet: lab-3tier-private (10.0.2.0/24)"]
                subgraph AppSG["SG: lab-3tier-app-sg"]
                    App["EC2: app.lab.local<br/>Rocky Linux 9 (t3.micro)<br/>Private IP: 10.0.2.10"]
                end
                subgraph DbSG["SG: lab-3tier-db-sg"]
                    DB["EC2: db.lab.local<br/>Rocky Linux 9 (t3.micro)<br/>Private IP: 10.0.2.20"]
                end
            end
        end
    end

    Admin -->|"TCP 22 (SSH), 80 (HTTP), 443 (HTTPS)"| IGW
    IGW --> Web
    Web -->|"TCP 22 (SSH), 8080"| App
    Web -->|"TCP 22 (SSH ProxyJump)"| DB
    App -->|"TCP 3306"| DB
    PrivSub -.->|"0.0.0.0/0 outbound (dnf)"| NAT
    NAT -.-> IGW
```

## Terraform module structure

```mermaid
flowchart LR
    Root["main.tf<br/>(provider aws + data.aws_ami.rocky9 + SSH key pair)"]
    Net["modules/network<br/>VPC, Subnets, IGW, NAT, Route Tables, Route 53"]
    WebMod["modules/web<br/>web SG, web EC2, EIP, web A record"]
    AppMod["modules/app-tier<br/>app & db SGs, app & db EC2s, A records"]

    Root --> Net
    Root --> WebMod
    Root --> AppMod
    Net -->|"vpc_id, public_subnet_id, private_zone_id"| WebMod
    Net -->|"vpc_id, private_subnet_id, private_zone_id"| AppMod
    WebMod -->|"web_security_group_id"| AppMod
```

## Detailed Terraform resource graph

```mermaid
flowchart TB
    subgraph Root["Root (main.tf)"]
        AMI["data.aws_ami.rocky9<br/>owners: 792107900819<br/>Rocky-9-EC2-Base-9.*x86_64*"]
        TLSKey["tls_private_key.lab<br/>algorithm: ED25519"]
        KeyPair["aws_key_pair.lab<br/>key_name: var.key_name"]
        PemFile["local_sensitive_file.private_key<br/>./lab-devops.pem (0400)"]

        TLSKey --> KeyPair
        TLSKey --> PemFile
    end

    subgraph Network["module.network (modules/network/main.tf)"]
        AZ["data.aws_availability_zones.available"]
        VPC["aws_vpc.main<br/>10.0.0.0/16<br/>dns_support + dns_hostnames"]
        IGW["aws_internet_gateway.main"]
        PubSub["aws_subnet.public<br/>10.0.1.0/24"]
        PrivSub["aws_subnet.private<br/>10.0.2.0/24"]
        NatEIP["aws_eip.nat"]
        NAT["aws_nat_gateway.main"]
        PubRT["aws_route_table.public<br/>0.0.0.0/0 → igw"]
        PubRTA["aws_route_table_association.public"]
        PrivRT["aws_route_table.private<br/>0.0.0.0/0 → nat"]
        PrivRTA["aws_route_table_association.private"]
        R53Zone["aws_route53_zone.private<br/>lab.local"]

        VPC --> IGW
        VPC --> PubSub
        VPC --> PrivSub
        AZ --> PubSub
        AZ --> PrivSub
        NatEIP --> NAT
        PubSub --> NAT
        IGW -.->|"depends_on"| NAT
        VPC --> PubRT
        IGW --> PubRT
        PubSub --> PubRTA
        PubRT --> PubRTA
        VPC --> PrivRT
        NAT --> PrivRT
        PrivSub --> PrivRTA
        PrivRT --> PrivRTA
        VPC --> R53Zone
    end

    subgraph Web["module.web (modules/web/main.tf)"]
        WebSG["aws_security_group.web<br/>in: 22, 80, 443 ← admin_cidr<br/>out: all"]
        WebEC2["aws_instance.web<br/>10.0.1.10 | t3.micro | 20GB gp3<br/>hostname: web.lab.local"]
        WebEIP["aws_eip.web"]
        WebDNS["aws_route53_record.web<br/>A: web.lab.local"]

        WebSG --> WebEC2
        WebEC2 --> WebEIP
        WebEC2 --> WebDNS
    end

    subgraph AppTier["module.app_tier (modules/app-tier/main.tf)"]
        AppSG["aws_security_group.app<br/>in: 22, 8080 ← web_sg<br/>out: all"]
        DbSG["aws_security_group.db<br/>in: 22 ← web_sg, 3306 ← app_sg<br/>out: all"]
        AppEC2["aws_instance.app<br/>10.0.2.10 | t3.micro | 20GB gp3<br/>hostname: app.lab.local"]
        DbEC2["aws_instance.db<br/>10.0.2.20 | t3.micro | 20GB gp3<br/>hostname: db.lab.local"]
        AppDNS["aws_route53_record.app<br/>A: app.lab.local"]
        DbDNS["aws_route53_record.db<br/>A: db.lab.local"]

        AppSG --> DbSG
        AppSG --> AppEC2
        DbSG --> DbEC2
        AppEC2 --> AppDNS
        DbEC2 --> DbDNS
    end

    %% Cross-module wiring
    VPC --> WebSG
    PubSub --> WebEC2
    AMI --> WebEC2
    KeyPair --> WebEC2
    R53Zone --> WebDNS

    VPC --> AppSG
    VPC --> DbSG
    WebSG --> AppSG
    WebSG --> DbSG
    PrivSub --> AppEC2
    PrivSub --> DbEC2
    AMI --> AppEC2
    AMI --> DbEC2
    KeyPair --> AppEC2
    KeyPair --> DbEC2
    R53Zone --> AppDNS
    R53Zone --> DbDNS
```

## Plan changes (`terraform plan`, 24 to add)

Plan summary: `24 to add, 0 to change, 0 to destroy` in `ap-northeast-1`, AMI `ami-0567870073d0ce860`.

```mermaid
flowchart TB
    subgraph Root["+ Root (3 to add)"]
        R1["+ tls_private_key.lab<br/>ED25519"]
        R2["+ aws_key_pair.lab<br/>key_name: lab-devops"]
        R3["+ local_sensitive_file.private_key<br/>./lab-devops.pem (0400)"]
        R1 --> R2
        R1 --> R3
    end

    subgraph Net["+ module.network (11 to add)"]
        N1["+ aws_vpc.main<br/>10.0.0.0/16"]
        N2["+ aws_internet_gateway.main<br/>lab-3tier-igw"]
        N3["+ aws_subnet.public<br/>10.0.1.0/24 · ap-northeast-1a"]
        N4["+ aws_subnet.private<br/>10.0.2.0/24 · ap-northeast-1a"]
        N5["+ aws_eip.nat<br/>lab-3tier-nat-eip"]
        N6["+ aws_nat_gateway.main<br/>lab-3tier-nat"]
        N7["+ aws_route_table.public<br/>0.0.0.0/0 → igw"]
        N8["+ aws_route_table_association.public"]
        N9["+ aws_route_table.private<br/>0.0.0.0/0 → nat"]
        N10["+ aws_route_table_association.private"]
        N11["+ aws_route53_zone.private<br/>lab.local"]

        N1 --> N2 & N3 & N4 & N7 & N9 & N11
        N5 & N3 --> N6
        N2 -.-> N6
        N2 --> N7 --> N8
        N3 --> N8
        N6 --> N9 --> N10
        N4 --> N10
    end

    subgraph Web["+ module.web (4 to add)"]
        W1["+ aws_security_group.web<br/>in: 22, 80, 443 ← ADMIN_IP/32"]
        W2["+ aws_instance.web<br/>ami-0567870073d0ce860 · t3.micro<br/>10.0.1.10 · 20GB gp3"]
        W3["+ aws_eip.web<br/>lab-3tier-web-eip"]
        W4["+ aws_route53_record.web<br/>A: web.lab.local → 10.0.1.10"]

        W1 --> W2
        W2 --> W3 & W4
    end

    subgraph App["+ module.app_tier (6 to add)"]
        A1["+ aws_security_group.app<br/>in: 22, 8080 ← web_sg"]
        A2["+ aws_security_group.db<br/>in: 22 ← web_sg, 3306 ← app_sg"]
        A3["+ aws_instance.app<br/>ami-0567870073d0ce860 · t3.micro<br/>10.0.2.10 · 20GB gp3"]
        A4["+ aws_instance.db<br/>ami-0567870073d0ce860 · t3.micro<br/>10.0.2.20 · 20GB gp3"]
        A5["+ aws_route53_record.app<br/>A: app.lab.local → 10.0.2.10"]
        A6["+ aws_route53_record.db<br/>A: db.lab.local → 10.0.2.20"]

        A1 --> A2 & A3
        A2 --> A4
        A3 --> A5
        A4 --> A6
    end

    subgraph Out["+ Outputs (5 to add)"]
        O1["web_public_ip · web_private_ip (10.0.1.10)<br/>app_private_ip (10.0.2.10) · db_private_ip (10.0.2.20)<br/>ssh_commands (web, app, db)"]
    end

    %% Cross-module links
    N1 --> W1 & A1 & A2
    N3 --> W2
    N4 --> A3 & A4
    R2 --> W2 & A3 & A4
    W1 --> A1 & A2
    N11 --> W4 & A5 & A6
    W3 & W2 & A3 & A4 -.-> Out
```

## Plan outputs

```mermaid
flowchart LR
    subgraph Sources["Resources that feed outputs"]
        EIPWeb["+ module.web.aws_eip.web<br/>public_ip: (known after apply)"]
        WebEC2["+ module.web.aws_instance.web<br/>private_ip: 10.0.1.10"]
        AppEC2["+ module.app_tier.aws_instance.app<br/>private_ip: 10.0.2.10"]
        DbEC2["+ module.app_tier.aws_instance.db<br/>private_ip: 10.0.2.20"]
    end

    subgraph Outputs["+ Changes to Outputs (5 to add)"]
        O1["web_public_ip<br/>(known after apply)"]
        O2["web_private_ip<br/>10.0.1.10"]
        O3["app_private_ip<br/>10.0.2.10"]
        O4["db_private_ip<br/>10.0.2.20"]
        O5["ssh_commands<br/>(known after apply)"]
    end

    subgraph SSH["ssh_commands values"]
        S1["web: ssh -i lab-devops.pem rocky@WEB_PUBLIC_IP"]
        S2["app: ssh -i lab-devops.pem -J rocky@WEB_PUBLIC_IP rocky@10.0.2.10"]
        S3["db: ssh -i lab-devops.pem -J rocky@WEB_PUBLIC_IP rocky@10.0.2.20"]
    end

    EIPWeb --> O1
    WebEC2 --> O2
    AppEC2 --> O3
    DbEC2 --> O4

    O1 --> O5
    O2 --> O5
    O3 --> O5
    O4 --> O5

    O5 --> S1
    O5 --> S2
    O5 --> S3
```

## Managed state & destroy scope (`terraform state list`)

Running `terraform destroy` removes all **24 managed resources** below (the 2 `data.*` sources are read-only and nothing is deleted in AWS for them):

- **Root (3 resources + 1 data source)**
  - `data.aws_ami.rocky9` *(read-only)*
  - `tls_private_key.lab`
  - `aws_key_pair.lab`
  - `local_sensitive_file.private_key` *(deletes `./lab-devops.pem`)*
- **`module.network` (11 resources + 1 data source)**
  - `module.network.data.aws_availability_zones.available` *(read-only)*
  - `module.network.aws_vpc.main`
  - `module.network.aws_internet_gateway.main`
  - `module.network.aws_subnet.public`
  - `module.network.aws_subnet.private`
  - `module.network.aws_eip.nat`
  - `module.network.aws_nat_gateway.main`
  - `module.network.aws_route_table.public`
  - `module.network.aws_route_table_association.public`
  - `module.network.aws_route_table.private`
  - `module.network.aws_route_table_association.private`
  - `module.network.aws_route53_zone.private`
- **`module.web` (4 resources)**
  - `module.web.aws_security_group.web`
  - `module.web.aws_instance.web`
  - `module.web.aws_eip.web`
  - `module.web.aws_route53_record.web`
- **`module.app_tier` (6 resources)**
  - `module.app_tier.aws_security_group.app`
  - `module.app_tier.aws_security_group.db`
  - `module.app_tier.aws_instance.app`
  - `module.app_tier.aws_instance.db`
  - `module.app_tier.aws_route53_record.app`
  - `module.app_tier.aws_route53_record.db`

```
