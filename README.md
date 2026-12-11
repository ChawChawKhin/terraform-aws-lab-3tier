
# terraform-aws-lab-3tier

The Week 2 Rocky Linux homework rebuilt as Terraform on AWS: a web host serving
two HTTPS virtual hosts in a public subnet, with app and db hosts in a private
subnet reachable only through security group references.



## Architecture

![AWS architecture](docs/architecture.excalidraw.svg)

Three tiers in one VPC: `web` in the public subnet serving two HTTPS virtual
hosts, `app` and `db` in the private subnet. The arrows are security group
rules — app accepts 8080 from the web group only, db accepts 3306 from the app
group only, which is how the firewalld rich rules from Task 14 translate.

## Architecture

![AWS architecture](docs/architecture.excalidraw.svg)

Three tiers in one VPC: `web` in the public subnet serving two HTTPS virtual
hosts, `app` and `db` in the private subnet. The arrows are security group
rules — app accepts 8080 from the web group only, db accepts 3306 from the app
group only, which is how the firewalld rich rules from Task 14 translate.

## Layout

| Path                | Purpose                                              |
| ------------------- | ---------------------------------------------------- |
| `main.tf`           | Entrypoint. Provider plus the nested module calls.   |
| `modules/network`   | VPC, subnets, internet gateway, NAT, Route 53 zone.  |
| `modules/web`       | Web instance, Elastic IP, httpd and the two vhosts.  |
| `modules/app-tier`  | App and db instances and their security groups.      |
| `examples/lab`      | A full working example of the stack.                 |

## Usage

    cp terraform.tfvars.example terraform.tfvars
    terraform init
    terraform plan

Set `admin_cidr` to your own public IP before the first apply. Run
`curl -s ifconfig.me` to find it.

## How this maps to the Linux homework

| Homework step               | AWS equivalent                                  |
| --------------------------- | ----------------------------------------------- |
| Static IP via `nmcli`       | Fixed `private_ip` on each instance             |
| `/etc/hosts` entries        | Route 53 private hosted zone                    |
| firewalld rich rules        | Security groups referencing the source group    |
| `ssh-copy-id` to each VM    | EC2 key pair plus `user_data`                   |
| Reboot test                 | Instance stop/start with an Elastic IP on web   |
