# terraform-aws-lab-3tier

The Week 2 Rocky Linux homework rebuilt as Terraform on AWS: a web host serving
two HTTPS virtual hosts in a public subnet, with app and db hosts in a private
subnet reachable only through security group references.

## Architecture

Three tiers in one VPC: `web` in the public subnet serving two HTTPS virtual
hosts, `app` and `db` in the private subnet. The arrows are security group
rules — app accepts 8080 from the web group only, db accepts 3306 from the app
group only, which is how the firewalld rich rules from Task 14 translate.

```mermaid
flowchart TB
    Admin["Admin PC<br/>(var.admin_cidr)"]

    subgraph AWS["AWS Region: ap-northeast-1"]
        subgraph VPC["VPC: lab-3tier-vpc (10.0.0.0/16)"]
            IGW["Internet Gateway"]
            R53["Route 53 Private Hosted Zone (lab.local)<br/>web → 10.0.1.10 · app → 10.0.2.10 · db → 10.0.2.20"]

            subgraph PubSub["Public Subnet (10.0.1.0/24)"]
                NAT["NAT Gateway"]
                Web["EC2: web.lab.local<br/>Rocky Linux 9 · 10.0.1.10<br/>Elastic IP"]
            end

            subgraph PrivSub["Private Subnet (10.0.2.0/24)"]
                App["EC2: app.lab.local<br/>Rocky Linux 9 · 10.0.2.10"]
                DB["EC2: db.lab.local<br/>Rocky Linux 9 · 10.0.2.20"]
            end
        end
    end

    Admin -->|"22, 80, 443"| IGW --> Web
    Web -->|"22, 8080"| App
    Web -->|"22 (ProxyJump)"| DB
    App -->|"3306"| DB
    PrivSub -.->|"outbound (dnf)"| NAT -.-> IGW
```

### Interactive resource graph

[![Interactive resource graph preview](docs/architecture-preview.png)](https://chawchawkhin.github.io/terraform-aws-lab-3tier/architecture.html)

Click the image to open the live, clickable version on GitHub Pages.

More detail:

- [`docs/architecture.md`](docs/architecture.md): full Terraform resource graph, module structure, plan changes, and outputs (Mermaid, renders on GitHub).
- [Interactive resource graph](https://chawchawkhin.github.io/terraform-aws-lab-3tier/architecture.html) (GitHub Pages): clickable, zoomable view of every resource and output. The source is at [`docs/architecture.html`](docs/architecture.html).
- [`docs/architecture_excalidraw.svg`](docs/architecture_excalidraw.svg): the original hand-drawn diagram.

## Layout

| Path                | Purpose                                              |
| ------------------- | ---------------------------------------------------- |
| `main.tf`           | Entrypoint. Provider plus the nested module calls.   |
| `modules/network`   | VPC, subnets, internet gateway, NAT, Route 53 zone.  |
| `modules/web`       | Web instance, Elastic IP, httpd and the two vhosts.  |
| `modules/app-tier`  | App and db instances and their security groups.      |
| `examples/lab`      | A full working example of the stack.                 |

## Usage

```bash
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform plan
```

Set `admin_cidr` to your own public IP before the first apply. Run
`curl -s ifconfig.me` to find it.

## How this maps to the Linux homework

| Homework step               | AWS equivalent                                  |
| --------------------------- | ----------------------------------------------- |
| Static IP via `nmcli`       | Fixed `private_ip` on each instance             |
| `/etc/hosts` entries        | Route 53 private hosted zone                    |
| firewalld rich rules        | Security groups referencing the source group    |
| `ssh-copy-id` to each VM    | Terraform-generated EC2 key pair plus `user_data` |
| Reboot test                 | Instance stop/start with an Elastic IP on web   |
